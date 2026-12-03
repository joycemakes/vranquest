import html from '../report/index.html?raw';
import css from '../report/visitors.css?raw';
import script from '../report/visitors.js?raw';

export function reportPage(request: Request): Response | null {
  const pathname = new URL(request.url).pathname;
  const pages: Record<string, [string, string]> = {
    '/': [html, 'text/html; charset=utf-8'],
    '/visitors': [html, 'text/html; charset=utf-8'],
    '/visitors/': [html, 'text/html; charset=utf-8'],
    '/report.css': [css, 'text/css; charset=utf-8'],
    '/report.js': [script, 'application/javascript; charset=utf-8'],
  };
  const page = pages[pathname];
  if (!page) return null;
  if (!['GET', 'HEAD'].includes(request.method)) return new Response(null, {status: 405});
  // This shell contains no visitor data. Every report request requires the
  // short-lived token issued by the shared server-side password check.
  return new Response(request.method === 'HEAD' ? null : page[0], {headers: {
    'Content-Type': page[1], 'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff', 'Referrer-Policy': 'no-referrer',
    'X-Robots-Tag': 'noindex, nofollow',
  }});
}
