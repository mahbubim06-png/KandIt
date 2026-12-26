import { createClient } from "npm:@supabase/supabase-js@2";
import { createRemoteJWKSet, jwtVerify } from "npm:jose@5";

const FIREBASE_PROJECT_ID =
  Deno.env.get("FIREBASE_PROJECT_ID") ?? "kandit-32400";
const BUCKET_NAME =
  Deno.env.get("PROFILE_PHOTOS_BUCKET") ?? "profile-photos";
const MAX_FILE_BYTES = 5 * 1024 * 1024; // 5 MB
const MAX_MULTIPART_OVERHEAD_BYTES = 64 * 1024; // 64 KB for form boundaries/headers
const TOKEN_CLOCK_SKEW_SECONDS = 300;
const STORAGE_LIST_PAGE_SIZE = 100;
const STORAGE_REMOVE_BATCH_SIZE = 100;
const MAX_STORAGE_LIST_PAGES = 50;

class HttpError extends Error {
  readonly status: number;

  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

const FIREBASE_JWKS = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, DELETE, OPTIONS",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-firebase-token",
};

function jsonResponse(
  body: Record<string, unknown>,
  status = 200,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...CORS_HEADERS,
      "Content-Type": "application/json",
    },
  });
}

function extractFirebaseToken(req: Request): string | null {
  const explicitToken = req.headers.get("x-firebase-token")?.trim();
  if (explicitToken) {
    return explicitToken;
  }

  const authHeader = req.headers.get("authorization")?.trim();
  if (authHeader && authHeader.toLowerCase().startsWith("bearer ")) {
    const bearer = authHeader.slice(7).trim();
    // Firebase ID tokens are 3-segment JWTs; avoid mistaking publishable keys.
    if (bearer.split(".").length === 3) {
      return bearer;
    }
  }
  return null;
}

async function verifyFirebaseIdToken(token: string): Promise<string> {
  const { payload } = await jwtVerify(token, FIREBASE_JWKS, {
    algorithms: ["RS256"],
    issuer: `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`,
    audience: FIREBASE_PROJECT_ID,
  });

  const uid = payload.sub;
  if (
    typeof uid !== "string" ||
    uid.length === 0 ||
    uid.length > 128 ||
    !/^[A-Za-z0-9_-]{1,128}$/.test(uid)
  ) {
    throw new Error("Invalid Firebase UID in token subject.");
  }

  const authTime = payload.auth_time;
  const issuedAt = payload.iat;
  const nowSeconds = Math.floor(Date.now() / 1000);
  if (
    typeof authTime !== "number" ||
    !Number.isFinite(authTime) ||
    authTime <= 0 ||
    authTime > nowSeconds + TOKEN_CLOCK_SKEW_SECONDS
  ) {
    throw new Error("Invalid auth_time claim.");
  }

  if (
    typeof issuedAt !== "number" ||
    !Number.isFinite(issuedAt) ||
    issuedAt <= 0 ||
    issuedAt > nowSeconds + TOKEN_CLOCK_SKEW_SECONDS
  ) {
    throw new Error("Invalid iat claim.");
  }

  return uid;
}

interface DetectedImage {
  contentType: "image/jpeg" | "image/png" | "image/webp";
  extension: "jpg" | "png" | "webp";
}

function detectImageType(bytes: Uint8Array): DetectedImage | null {
  if (bytes.length < 12) return null;

  // JPEG: FF D8 FF
  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return { contentType: "image/jpeg", extension: "jpg" };
  }

  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47 &&
    bytes[4] === 0x0d &&
    bytes[5] === 0x0a &&
    bytes[6] === 0x1a &&
    bytes[7] === 0x0a
  ) {
    return { contentType: "image/png", extension: "png" };
  }

  // WebP: "RIFF" .... "WEBP"
  if (
    bytes[0] === 0x52 &&
    bytes[1] === 0x49 &&
    bytes[2] === 0x46 &&
    bytes[3] === 0x46 &&
    bytes[8] === 0x57 &&
    bytes[9] === 0x45 &&
    bytes[10] === 0x42 &&
    bytes[11] === 0x50
  ) {
    return { contentType: "image/webp", extension: "webp" };
  }

  return null;
}

function validateContentLength(req: Request, isMultipart: boolean): void {
  const rawContentLength = req.headers.get("content-length")?.trim();
  if (!rawContentLength) {
    return;
  }

  if (!/^\d+$/.test(rawContentLength)) {
    throw new HttpError(400, "Invalid Content-Length header.");
  }

  const contentLength = Number(rawContentLength);
  if (!Number.isSafeInteger(contentLength)) {
    throw new HttpError(413, "Profile photo exceeds the 5 MB limit.");
  }

  if (contentLength === 0) {
    throw new HttpError(400, "Uploaded image is empty.");
  }

  const maxAllowedBytes = isMultipart
    ? MAX_FILE_BYTES + MAX_MULTIPART_OVERHEAD_BYTES
    : MAX_FILE_BYTES;
  if (contentLength > maxAllowedBytes) {
    throw new HttpError(413, "Profile photo exceeds the 5 MB limit.");
  }
}

async function readBodyWithLimit(
  req: Request,
  maxBytes: number,
): Promise<Uint8Array> {
  if (!req.body) {
    return new Uint8Array(0);
  }

  const reader = req.body.getReader();
  const chunks: Uint8Array[] = [];
  let totalBytes = 0;

  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) {
        break;
      }
      if (!value || value.byteLength === 0) {
        continue;
      }
      if (value.byteLength > maxBytes - totalBytes) {
        await reader.cancel().catch(() => {});
        throw new HttpError(413, "Profile photo exceeds the 5 MB limit.");
      }
      chunks.push(value);
      totalBytes += value.byteLength;
    }
  } finally {
    reader.releaseLock();
  }

  const combined = new Uint8Array(totalBytes);
  let offset = 0;
  for (const chunk of chunks) {
    combined.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return combined;
}

async function readUploadBytes(req: Request): Promise<Uint8Array> {
  const rawContentType = req.headers.get("content-type") ?? "";
  const isMultipart = rawContentType
    .toLowerCase()
    .includes("multipart/form-data");
  validateContentLength(req, isMultipart);

  const maxBodyBytes = isMultipart
    ? MAX_FILE_BYTES + MAX_MULTIPART_OVERHEAD_BYTES
    : MAX_FILE_BYTES;
  const bodyBytes = await readBodyWithLimit(req, maxBodyBytes);
  if (bodyBytes.byteLength === 0) {
    throw new HttpError(400, "Uploaded image is empty.");
  }

  if (isMultipart) {
    const formData = await new Response(bodyBytes, {
      headers: { "content-type": rawContentType },
    }).formData();
    const entry = formData.get("file");
    if (!(entry instanceof File)) {
      throw new HttpError(400, "Multipart form must include a 'file' field.");
    }
    if (entry.size === 0) {
      throw new HttpError(400, "Uploaded image is empty.");
    }
    if (entry.size > MAX_FILE_BYTES) {
      throw new HttpError(413, "Profile photo exceeds the 5 MB limit.");
    }
    const buffer = await entry.arrayBuffer();
    return new Uint8Array(buffer);
  }

  return bodyBytes;
}

interface DeletePhotosResult {
  deletedCount: number;
  incomplete: boolean;
}

class StorageCleanupError extends Error {
  readonly deletedCount: number;

  constructor(message: string, deletedCount: number) {
    super(message);
    this.deletedCount = deletedCount;
  }
}

async function deleteUserPhotos(
  supabaseAdmin: ReturnType<typeof createClient>,
  uid: string,
  keepFileName?: string,
): Promise<DeletePhotosResult> {
  const pathsToDelete: string[] = [];
  let offset = 0;
  let page = 0;
  let reachedPageLimit = false;

  while (true) {
    if (page >= MAX_STORAGE_LIST_PAGES) {
      reachedPageLimit = true;
      break;
    }
    page++;

    const { data: objects, error: listError } = await supabaseAdmin.storage
      .from(BUCKET_NAME)
      .list(uid, {
        limit: STORAGE_LIST_PAGE_SIZE,
        offset,
        sortBy: { column: "name", order: "asc" },
      });

    if (listError) {
      throw new StorageCleanupError(
        `Failed to list profile photos: ${listError.message}`,
        0,
      );
    }

    if (!objects || objects.length === 0) {
      break;
    }

    for (const obj of objects) {
      if (obj.name && obj.name !== keepFileName && obj.id !== null) {
        pathsToDelete.push(`${uid}/${obj.name}`);
      }
    }

    if (objects.length < STORAGE_LIST_PAGE_SIZE) {
      break;
    }

    offset += objects.length;
  }

  let incomplete = false;
  if (reachedPageLimit) {
    const { data: remainingObjects, error: probeError } =
      await supabaseAdmin.storage
        .from(BUCKET_NAME)
        .list(uid, {
          limit: STORAGE_LIST_PAGE_SIZE,
          offset,
          sortBy: { column: "name", order: "asc" },
        });

    if (probeError) {
      throw new StorageCleanupError(
        `Failed to verify remaining profile photos: ${probeError.message}`,
        0,
      );
    }

    if (remainingObjects && remainingObjects.length > 0) {
      incomplete = remainingObjects.some(
        (obj) => obj.name && obj.name !== keepFileName && obj.id !== null,
      ) || remainingObjects.length === STORAGE_LIST_PAGE_SIZE;
    }
  }

  let deletedCount = 0;
  for (let i = 0; i < pathsToDelete.length; i += STORAGE_REMOVE_BATCH_SIZE) {
    const batch = pathsToDelete.slice(i, i + STORAGE_REMOVE_BATCH_SIZE);
    const { error: removeError } = await supabaseAdmin.storage
      .from(BUCKET_NAME)
      .remove(batch);

    if (removeError) {
      throw new StorageCleanupError(
        `Failed to remove profile photos after deleting ${deletedCount} object(s): ${removeError.message}`,
        deletedCount,
      );
    }

    deletedCount += batch.length;
  }

  return { deletedCount, incomplete };
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }

  if (req.method !== "POST" && req.method !== "DELETE") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse(
      { error: "Server storage configuration is missing." },
      500,
    );
  }

  const firebaseToken = extractFirebaseToken(req);
  if (!firebaseToken) {
    return jsonResponse(
      { error: "Missing Firebase ID token." },
      401,
    );
  }

  let uid: string;
  try {
    uid = await verifyFirebaseIdToken(firebaseToken);
  } catch (error) {
    console.warn("Firebase token verification failed:", error);
    return jsonResponse(
      { error: "Invalid or expired Firebase ID token." },
      401,
    );
  }

  const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });

  if (req.method === "DELETE") {
    try {
      const { deletedCount, incomplete } = await deleteUserPhotos(
        supabaseAdmin,
        uid,
      );
      if (incomplete) {
        console.warn(
          `Incomplete profile photo deletion for uid ${uid}: deleted ${deletedCount} object(s), more than ${MAX_STORAGE_LIST_PAGES * STORAGE_LIST_PAGE_SIZE} objects exist.`,
        );
        return jsonResponse(
          {
            error:
              "Profile photo deletion was incomplete because more than 5,000 objects exist.",
            deleted: false,
            deletedCount,
            cleanupIncomplete: true,
            uid,
          },
          502,
        );
      }

      return jsonResponse({
        deleted: true,
        deletedCount,
        uid,
      });
    } catch (error) {
      console.error("Failed to delete profile photos:", error);
      return jsonResponse(
        { error: "Failed to delete profile photo." },
        502,
      );
    }
  }

  // POST: upload new photo, then delete previous photos for this uid.
  let bytes: Uint8Array;
  try {
    bytes = await readUploadBytes(req);
  } catch (error) {
    if (error instanceof HttpError) {
      return jsonResponse({ error: error.message }, error.status);
    }
    return jsonResponse({ error: "Invalid upload body." }, 400);
  }

  if (bytes.byteLength === 0) {
    return jsonResponse({ error: "Uploaded image is empty." }, 400);
  }

  if (bytes.byteLength > MAX_FILE_BYTES) {
    return jsonResponse(
      { error: "Profile photo exceeds the 5 MB limit." },
      413,
    );
  }

  const detected = detectImageType(bytes);
  if (!detected) {
    return jsonResponse(
      {
        error:
          "Unsupported image format. Please upload a JPEG, PNG, or WebP photo.",
      },
      415,
    );
  }

  const fileName = `avatar_${Date.now()}_${crypto.randomUUID().slice(0, 8)}.${detected.extension}`;
  const objectPath = `${uid}/${fileName}`;

  const { error: uploadError } = await supabaseAdmin.storage
    .from(BUCKET_NAME)
    .upload(objectPath, bytes, {
      contentType: detected.contentType,
      cacheControl: "3600",
      upsert: false,
    });

  if (uploadError) {
    console.error("Supabase Storage upload failed:", uploadError);
    return jsonResponse(
      { error: "Failed to store profile photo." },
      502,
    );
  }

  let deletedCount = 0;
  let cleanupFailed = false;
  let cleanupIncomplete = false;
  try {
    const cleanupResult = await deleteUserPhotos(supabaseAdmin, uid, fileName);
    deletedCount = cleanupResult.deletedCount;
    if (cleanupResult.incomplete) {
      cleanupFailed = true;
      cleanupIncomplete = true;
      console.warn(
        `Incomplete profile photo cleanup for uid ${uid}: deleted ${deletedCount} old object(s), more than ${MAX_STORAGE_LIST_PAGES * STORAGE_LIST_PAGE_SIZE} objects exist.`,
      );
    }
  } catch (error) {
    cleanupFailed = true;
    if (error instanceof StorageCleanupError) {
      deletedCount = error.deletedCount;
    }
    console.error("Failed to clean up previous profile photos:", error);
  }

  const { data: publicUrlData } = supabaseAdmin.storage
    .from(BUCKET_NAME)
    .getPublicUrl(objectPath);

  return jsonResponse({
    photoUrl: publicUrlData.publicUrl,
    path: objectPath,
    uid,
    deletedCount,
    ...(cleanupFailed ? { cleanupFailed: true } : {}),
    ...(cleanupIncomplete ? { cleanupIncomplete: true } : {}),
  });
});
