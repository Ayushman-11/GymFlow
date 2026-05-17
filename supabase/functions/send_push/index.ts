import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { GoogleAuth } from "npm:google-auth-library@9.14.1";

const projectId = Deno.env.get("FIREBASE_PROJECT_ID") ?? "";
const clientEmail = Deno.env.get("FIREBASE_CLIENT_EMAIL") ?? "";
const privateKey = (Deno.env.get("FIREBASE_PRIVATE_KEY") ?? "").replace(
    /\\n/g,
    "\n",
);

function jsonResponse(status: number, body: Record<string, unknown>) {
    return new Response(JSON.stringify(body), {
        status,
        headers: { "Content-Type": "application/json" },
    });
}

function extractTokens(userDoc: Record<string, unknown>): string[] {
    const fields = (userDoc["fields"] ?? {}) as Record<string, unknown>;
    const pushTokens = fields["pushTokens"] as Record<string, unknown> | undefined;
    const arrayValue = pushTokens?.["arrayValue"] as Record<string, unknown> | undefined;
    const values = (arrayValue?.["values"] ?? []) as Array<Record<string, unknown>>;

    return values
        .map((entry) => entry["stringValue"])
        .filter((value): value is string => typeof value === "string" && value.length > 0);
}

async function getAccessToken(): Promise<string> {
    const auth = new GoogleAuth({
        credentials: {
            project_id: projectId,
            client_email: clientEmail,
            private_key: privateKey,
        },
        scopes: ["https://www.googleapis.com/auth/cloud-platform"],
    });

    const client = await auth.getClient();
    const accessToken = await client.getAccessToken();

    if (typeof accessToken === "string") return accessToken;
    if (accessToken?.token) return accessToken.token;
    return "";
}

serve(async (req) => {
    if (req.method !== "POST") {
        return jsonResponse(405, { error: "Method not allowed" });
    }

    if (!projectId || !clientEmail || !privateKey) {
        return jsonResponse(500, { error: "Missing Firebase service account env" });
    }

    let payload: Record<string, unknown>;
    try {
        payload = (await req.json()) as Record<string, unknown>;
    } catch (_) {
        return jsonResponse(400, { error: "Invalid JSON body" });
    }

    const recipientUid = payload["recipientUid"] as string | undefined;
    const title = payload["title"] as string | undefined;
    const body = payload["body"] as string | undefined;
    const data = (payload["data"] ?? {}) as Record<string, string>;

    if (!recipientUid || !title || !body) {
        return jsonResponse(400, { error: "Missing recipientUid, title, or body" });
    }

    const token = await getAccessToken();
    if (!token) {
        return jsonResponse(500, { error: "Failed to fetch access token" });
    }

    const userUrl =
        `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/users/${recipientUid}`;
    const userResp = await fetch(userUrl, {
        headers: { Authorization: `Bearer ${token}` },
    });

    if (!userResp.ok) {
        return jsonResponse(userResp.status, {
            error: "Failed to fetch user tokens",
        });
    }

    const userDoc = (await userResp.json()) as Record<string, unknown>;
    const tokens = extractTokens(userDoc);

    if (tokens.length == 0) {
        return jsonResponse(200, { sent: 0, failed: 0, failures: [] });
    }

    const failures: Array<Record<string, string>> = [];
    let sent = 0;

    for (const deviceToken of tokens) {
        const fcmResp = await fetch(
            `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
            {
                method: "POST",
                headers: {
                    Authorization: `Bearer ${token}`,
                    "Content-Type": "application/json",
                },
                body: JSON.stringify({
                    message: {
                        token: deviceToken,
                        notification: { title, body },
                        data,
                    },
                }),
            },
        );

        if (fcmResp.ok) {
            sent += 1;
        } else {
            failures.push({ token: deviceToken, status: `${fcmResp.status}` });
        }
    }

    return jsonResponse(200, {
        sent,
        failed: failures.length,
        failures,
    });
});
