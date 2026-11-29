/** @format */

import { createHmac } from "crypto";
import { isIP } from "net";
import { createClient } from "@supabase/supabase-js";
import type { NextApiRequest, NextApiResponse } from "next";
import { getArticleReadershipConfig } from "~/lib/article-readership.server";

export const config = { api: { bodyParser: { sizeLimit: "1kb" } } };

const receiptPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
	res.setHeader("Cache-Control", "no-store");
	const settings = getArticleReadershipConfig();
	if (!settings) return res.status(404).end();

	if (req.method !== "POST") {
		res.setHeader("Allow", "POST");
		return res.status(405).end();
	}

	if (req.headers["sec-fetch-site"] !== "same-origin") return res.status(403).end();

	const { articleId, receiptId } = req.body ?? {};
	if (!Number.isInteger(articleId) || articleId < 1 || articleId > 2147483647) return res.status(400).end();
	if (typeof receiptId !== "string" || !receiptPattern.test(receiptId)) return res.status(400).end();

	// Vercel sets this header at its edge. For local development use the socket.
	const ip = process.env.VERCEL === "1" ? req.headers["x-vercel-forwarded-for"] : req.socket.remoteAddress;
	if (typeof ip !== "string" || !isIP(ip)) return res.status(400).end();

	const day = new Date().toISOString().slice(0, 10);
	const networkKey = createHmac("sha256", settings.serviceRole).update(`article-view:${day}:${ip}`).digest("hex");

	try {
		const supabase = createClient(settings.url, settings.serviceRole);
		const { error } = await supabase.rpc("record_article_view", {
			p_article_id: articleId,
			p_receipt_id: receiptId,
			p_network_key: networkKey,
		});
		if (error) throw error;
		return res.status(204).end();
	} catch {
		console.warn("[article-readership] View recording unavailable");
		return res.status(503).end();
	}
}
