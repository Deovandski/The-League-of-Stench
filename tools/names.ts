// The template's placeholders, REPO-NAME and Project name, and what they are in this repo. `npm run init` fills them in
// everywhere, tools/parts.ts in a part that is added later, and tools/template-diff.ts in the copy it compares with.
import fs from 'node:fs';
import path from 'node:path';

export interface Names {
  /** The repo's name on GitHub. */
  repo: string;
  /** The site's name, as people read it. None: "Project name" stays. */
  site?: string;
  /** Where the site is, when that isn't the template's https://deovandski.github.io/<repo>/. */
  address?: string;
}

/** Left alone by init: they talk about the placeholder on purpose, or look for it (the same list as in ci.yml). */
const ABOUT = /^(README\.md|package-lock\.json|\.github\/workflows\/.*|tools\/(init|names|test-new-repo)\.ts)$/;
const TEXT =
  /\.(astro|cfg|css|gd|godot|html|js|json|md|mjs|sha512|svg|ts|tscn|txt|webmanifest|yaml|yml)$|(^|\/)(LICENSE|\.[a-z]+)$/;

export const isText = (file: string): boolean => TEXT.test(file);
export const keepsPlaceholder = (file: string): boolean => ABOUT.test(file);

/** A file's text with the names filled in. `Project name` is only a placeholder in what people read: the site, the game, docs/ and the terms. */
export function fillNames(file: string, text: string, { repo, site, address }: Names): string {
  const placed = address ? text.replaceAll('https://deovandski.github.io/REPO-NAME/', () => address) : text;
  const named = placed.replaceAll('REPO-NAME', () => repo);
  return site && /^((src|game|docs)\/|TERMS\.md$)/.test(file) ? named.replaceAll('Project name', () => site) : named;
}

/** The names a repo already has, read from its src/lib/site.ts and site.config.json. */
export function namesOf(root: string): Names {
  const file = path.join(root, 'src/lib/site.ts');
  const text = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : '';
  const config = path.join(root, 'site.config.json');
  const { site: origin, base } = (fs.existsSync(config) ? JSON.parse(fs.readFileSync(config, 'utf8')) : {}) as {
    site?: string;
    base?: string;
  };
  return {
    address: origin && `${origin}${base ?? ''}/`,
    repo: text.match(/github\.com\/[\w-]+\/([\w.-]+)/)?.[1] ?? path.basename(root),
    site: text.match(/SITE_NAME = (['"])(.*?)\1/)?.[2],
  };
}
