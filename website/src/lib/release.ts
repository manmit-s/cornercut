import { SITE } from "./site-config";

export interface LatestReleaseInfo {
  tagName: string;
  version: string;
  apkName: string | null;
  downloadUrl: string;
  releaseUrl: string;
  sizeBytes: number | null;
  publishedAt: string | null;
  isLive: boolean;
}

interface GitHubAsset {
  name?: string;
  browser_download_url?: string;
  size?: number;
}

interface GitHubReleaseResponse {
  tag_name?: string;
  html_url?: string;
  published_at?: string;
  assets?: GitHubAsset[];
}

export const FALLBACK_RELEASE: LatestReleaseInfo = {
  tagName: `v${SITE.appVersion}`,
  version: SITE.appVersion,
  apkName: `CornerCut-v${SITE.appVersion}.apk`,
  downloadUrl: SITE.releasesLatestUrl,
  releaseUrl: SITE.releasesLatestUrl,
  sizeBytes: null,
  publishedAt: null,
  isLive: false,
};

export function formatBytes(bytes: number | null): string | null {
  if (bytes === null || !Number.isFinite(bytes) || bytes <= 0) {
    return null;
  }
  const mb = bytes / (1024 * 1024);
  return `${mb.toFixed(1)} MB`;
}

export function formatReleaseDate(iso: string | null): string | null {
  if (!iso) {
    return null;
  }
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) {
    return null;
  }
  return new Intl.DateTimeFormat("en-US", {
    month: "short",
    day: "numeric",
    year: "numeric",
  }).format(date);
}

export async function fetchLatestRelease(
  signal?: AbortSignal,
): Promise<LatestReleaseInfo> {
  const apiUrl = `https://api.github.com/repos/${SITE.repoOwner}/${SITE.repoName}/releases/latest`;
  const response = await fetch(apiUrl, {
    headers: { Accept: "application/vnd.github+json" },
    signal,
  });

  if (!response.ok) {
    throw new Error(`GitHub API responded with ${response.status}`);
  }

  const data = (await response.json()) as GitHubReleaseResponse;
  const tagName =
    typeof data.tag_name === "string" && data.tag_name.length > 0
      ? data.tag_name
      : FALLBACK_RELEASE.tagName;

  const assets = Array.isArray(data.assets) ? data.assets : [];
  const apkAsset =
    assets.find(
      (a) =>
        typeof a.name === "string" &&
        a.name.toLowerCase().endsWith(".apk") &&
        typeof a.browser_download_url === "string" &&
        a.browser_download_url.startsWith("https://"),
    ) ?? null;

  return {
    tagName,
    version: tagName.replace(/^v/i, ""),
    apkName: apkAsset?.name ?? null,
    downloadUrl: apkAsset?.browser_download_url ?? data.html_url ?? SITE.releasesLatestUrl,
    releaseUrl:
      typeof data.html_url === "string" && data.html_url.startsWith("https://")
        ? data.html_url
        : SITE.releasesLatestUrl,
    sizeBytes: typeof apkAsset?.size === "number" ? apkAsset.size : null,
    publishedAt: typeof data.published_at === "string" ? data.published_at : null,
    isLive: true,
  };
}
