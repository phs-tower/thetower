/** @format */

import { createClient } from "@supabase/supabase-js";
import type { article } from "@prisma/client";

export type RankedArticle = Pick<article, "id" | "title" | "category" | "month" | "year">;

export function getArticleReadershipConfig() {
	const url = process.env.ARTICLE_READERSHIP_SUPABASE_URL;
	const serviceRole = process.env.ARTICLE_READERSHIP_SUPABASE_SERVICE_ROLE;
	if (process.env.ARTICLE_READERSHIP_ENABLED !== "true" || !url || !serviceRole) return null;

	return { url, serviceRole };
}

export async function getMostReadArticles(): Promise<RankedArticle[]> {
	const config = getArticleReadershipConfig();
	if (!config) return [];

	try {
		const supabase = createClient(config.url, config.serviceRole);
		const { data, error } = await supabase.rpc("get_most_read_articles");
		if (error) throw error;
		return data ?? [];
	} catch {
		console.warn("[article-readership] Ranking unavailable");
		return [];
	}
}
