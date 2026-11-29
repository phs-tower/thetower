/** @format */

import { createClient } from "@supabase/supabase-js";
import type { article } from "@prisma/client";

export type RankedArticle = Pick<article, "id" | "title" | "category" | "month" | "year" | "img" | "authors">;

export function getArticleReadershipConfig() {
	const url = process.env.ARTICLE_READERSHIP_SUPABASE_URL;
	const serviceRole = process.env.ARTICLE_READERSHIP_SUPABASE_SERVICE_ROLE;
	if (process.env.ARTICLE_READERSHIP_ENABLED !== "true" || !url || !serviceRole) return null;

	return { url, serviceRole };
}

export async function getLatestIssueMostRead(featuredId: number | null): Promise<RankedArticle[] | null> {
	const config = getArticleReadershipConfig();
	if (!config) return null;

	try {
		const supabase = createClient(config.url, config.serviceRole);
		const { data, error } = await supabase.rpc("get_latest_issue_most_read", { p_featured_id: featuredId });
		if (error) throw error;
		return data ?? [];
	} catch {
		console.warn("[article-readership] Ranking unavailable");
		return null;
	}
}
