import { chromium } from "playwright";
import { execFile } from "node:child_process";
import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);
const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const outputDir = path.join(repoRoot, "content", "raw-video", "screen-recordings");
const tempDir = path.join(outputDir, ".tmp-playwright");
const repoUrl = "https://github.com/huajianyu521-ops/codex-watch-ultra";
const browserExecutablePath =
  process.env.BROWSER_EXECUTABLE_PATH ||
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";

async function wait(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function convertToMP4(input, output) {
  await execFileAsync("ffmpeg", [
    "-y",
    "-i",
    input,
    "-vf",
    "fps=30,format=yuv420p",
    "-c:v",
    "libx264",
    "-preset",
    "veryfast",
    "-crf",
    "18",
    "-movflags",
    "+faststart",
    output,
  ]);
}

async function cleanGitHubChrome(page) {
  await page.addStyleTag({
    content: `
      body { background: #0d1117 !important; }
      .js-cookie-consent-banner,
      [data-testid="cookie-consent-banner"],
      footer { display: none !important; }
      .Header { box-shadow: none !important; }
    `,
  });
}

async function recordClip({ name, viewport, run }) {
  await fs.mkdir(tempDir, { recursive: true });
  await fs.mkdir(outputDir, { recursive: true });

  const browser = await chromium.launch({
    headless: true,
    executablePath: browserExecutablePath,
  });
  const context = await browser.newContext({
    viewport,
    deviceScaleFactor: 1,
    colorScheme: "dark",
    recordVideo: {
      dir: tempDir,
      size: viewport,
    },
  });
  const page = await context.newPage();
  page.setDefaultTimeout(15_000);
  page.setDefaultNavigationTimeout(45_000);
  const video = page.video();

  try {
    await run(page);
    await wait(1000);
  } finally {
    await context.close();
    await browser.close();
  }

  const webm = video ? await video.path() : null;
  if (!webm) {
    throw new Error(`No video was recorded for ${name}`);
  }

  const webmOut = path.join(outputDir, `${name}.webm`);
  const mp4Out = path.join(outputDir, `${name}.mp4`);
  await fs.rename(webm, webmOut);
  await convertToMP4(webmOut, mp4Out);
  return { webmOut, mp4Out };
}

async function scrollSmooth(page, amount, steps = 8) {
  const step = amount / steps;
  for (let index = 0; index < steps; index += 1) {
    await page.mouse.wheel(0, step);
    await wait(250);
  }
}

async function main() {
  const outputs = [];

  outputs.push(
    await recordClip({
      name: "01-github-readme-desktop",
      viewport: { width: 1920, height: 1080 },
      run: async (page) => {
        await page.goto(repoUrl, { waitUntil: "domcontentloaded" });
        await cleanGitHubChrome(page);
        await wait(1800);
        await scrollSmooth(page, 900, 9);
        await wait(900);
        await scrollSmooth(page, 950, 8);
        await wait(900);
        await page.keyboard.press("Home");
        await wait(1200);
      },
    }),
  );

  outputs.push(
    await recordClip({
      name: "02-github-release-issues-desktop",
      viewport: { width: 1920, height: 1080 },
      run: async (page) => {
        await page.goto(`${repoUrl}/releases/tag/v0.1.0`, { waitUntil: "domcontentloaded" });
        await cleanGitHubChrome(page);
        await wait(1800);
        await page.goto(`${repoUrl}/issues`, { waitUntil: "domcontentloaded" });
        await cleanGitHubChrome(page);
        await wait(1200);
        await scrollSmooth(page, 480, 5);
        await wait(1200);
      },
    }),
  );

  outputs.push(
    await recordClip({
      name: "03-github-vertical-short",
      viewport: { width: 1080, height: 1920 },
      run: async (page) => {
        await page.goto(repoUrl, { waitUntil: "domcontentloaded" });
        await cleanGitHubChrome(page);
        await wait(1500);
        await scrollSmooth(page, 1200, 10);
        await wait(900);
        await page.goto(`${repoUrl}/releases/tag/v0.1.0`, { waitUntil: "domcontentloaded" });
        await cleanGitHubChrome(page);
        await wait(1200);
        await page.goto(`${repoUrl}/issues`, { waitUntil: "domcontentloaded" });
        await cleanGitHubChrome(page);
        await wait(1400);
      },
    }),
  );

  for (const output of outputs) {
    console.log(output.mp4Out);
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
