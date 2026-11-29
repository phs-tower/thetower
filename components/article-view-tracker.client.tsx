/** @format */

import { useEffect } from "react";

export default function ArticleViewTracker({ articleId }: { articleId: number }) {
	useEffect(() => {
		const key = `tower:article-view:${articleId}`;

		const record = async () => {
			try {
				const previous = sessionStorage.getItem(key);
				if (previous === "counted") return;

				const receiptId = previous ?? crypto.randomUUID();
				sessionStorage.setItem(key, receiptId);
				const response = await fetch("/api/article-view", {
					method: "POST",
					headers: { "Content-Type": "application/json" },
					body: JSON.stringify({ articleId, receiptId }),
					keepalive: true,
				});
				if (response.ok) sessionStorage.setItem(key, "counted");
			} catch {
				// Tracking is optional when the browser blocks storage or networking.
			}
		};

		// Wait for a visible page so preloaded or background pages do not count.
		const recordWhenVisible = () => {
			if (document.visibilityState !== "visible") return;
			document.removeEventListener("visibilitychange", recordWhenVisible);
			void record();
		};

		document.addEventListener("visibilitychange", recordWhenVisible);
		recordWhenVisible();
		return () => document.removeEventListener("visibilitychange", recordWhenVisible);
	}, [articleId]);

	return null;
}
