import fs from 'node:fs';
import path from 'node:path';
import { Marked } from 'marked';

export const GITHUB_REPO_URL = 'https://github.com/amatesi/gpo-skill';

export interface DocPage {
  slug: string;
  title: string;
  subtitle: string;
  html: string;
  sourcePath: string;
}

export interface NavItem {
  label: string;
  href: string;
}

const REPO_ROOT = path.resolve(process.cwd(), '..');

export const REFERENCE_SLUGS: { slug: string; label: string }[] = [
  { slug: 'design', label: 'Design & OU Architecture' },
  { slug: 'processing', label: 'Processing & Troubleshooting' },
  { slug: 'user-state', label: 'User State & Profiles' },
  { slug: 'gpmc', label: 'GPMC & Automation' },
  { slug: 'agpm', label: 'AGPM Lifecycle & Change Control' },
  { slug: 'operations', label: 'Operations & Delegation' },
  { slug: 'hardening', label: 'Two-Layer Security Hardening' },
  { slug: 'modernization', label: 'Hybrid & Intune Coexistence' },
];

export const SIDEBAR_NAV: NavItem[] = [
  { label: 'Overview (README)', href: '/' },
  { label: 'Skill Entrypoint (SKILL.md)', href: '/skill/' },
  { label: 'Eval Rubric & Benchmark', href: '/evals/' },
  ...REFERENCE_SLUGS.map((r) => ({
    label: r.label,
    href: `/references/${r.slug}/`,
  })),
];

function slugifyHeading(text: string): string {
  return text
    .toLowerCase()
    .replace(/<[^>]+>/g, '')
    .replace(/[^\w\s-]/g, '')
    .trim()
    .replace(/\s+/g, '-');
}

function stripFrontmatter(md: string): string {
  return md.replace(/^---\r?\n[\s\S]*?\r?\n---\r?\n*/, '');
}

function extractTitle(md: string, fallback: string): string {
  const match = md.match(/^#\s+(.+)$/m);
  return match ? match[1].trim() : fallback;
}

function rewriteLinks(md: string): string {
  return md.replace(/\]\(([^)]+)\)/g, (_full, rawHref: string) => {
    const href = rawHref.trim();
    if (/^(https?:|mailto:|#)/i.test(href)) {
      return `](${href})`;
    }

    const [filePart, hashPart] = href.split('#');
    const hash = hashPart ? `#${hashPart}` : '';

    // references/<slug>.md or skills/gpo-skill/references/<slug>.md
    const refMatch = filePart.match(/(?:skills\/gpo-skill\/)?references\/([a-z0-9-]+)\.md$/i);
    if (refMatch) {
      return `](/references/${refMatch[1]}/${hash})`;
    }

    // SKILL.md
    if (/(?:skills\/gpo-skill\/)?SKILL\.md$/i.test(filePart)) {
      return `](/skill/${hash})`;
    }

    // evals/rubric.md
    if (/evals\/rubric\.md$/i.test(filePart)) {
      return `](/evals/${hash})`;
    }

    // scripts/*.ps1 -> link to GitHub blob
    const scriptMatch = filePart.match(/(?:skills\/gpo-skill\/)?(scripts\/[^\s)]+\.ps1)$/i);
    if (scriptMatch) {
      return `](${GITHUB_REPO_URL}/blob/main/skills/gpo-skill/${scriptMatch[1]})`;
    }

    // README.md
    if (/README\.md$/i.test(filePart)) {
      return `](/${hash})`;
    }

    return `](${href})`;
  });
}

function renderMarkdown(md: string): string {
  const marked = new Marked({
    gfm: true,
    breaks: false,
    renderer: {
      heading({ tokens, depth }) {
        const text = this.parser.parseInline(tokens);
        const id = slugifyHeading(text);
        return `<h${depth} id="${id}">${text}</h${depth}>\n`;
      },
    },
  });
  return marked.parse(md) as string;
}

export function loadDoc(relPath: string, slug: string, fallbackTitle: string, subtitle: string): DocPage {
  const absPath = path.join(REPO_ROOT, relPath);
  const raw = fs.readFileSync(absPath, 'utf-8');
  const cleaned = rewriteLinks(stripFrontmatter(raw));
  const title = extractTitle(cleaned, fallbackTitle);
  const html = renderMarkdown(cleaned);
  return {
    slug,
    title,
    subtitle,
    html,
    sourcePath: relPath,
  };
}
