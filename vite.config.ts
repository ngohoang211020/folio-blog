import { defineConfig, type Plugin } from "vite";
import vinext from "vinext";
import { cloudflare } from "@cloudflare/vite-plugin";

/**
 * shiki, mermaid, pdfjs-dist and the CodeMirror playground editor are strictly client-only (loaded inside useEffect).
 * Stubbing them in server environments (ssr/rsc) keeps the Cloudflare Worker bundle
 * well below the 3 MB compressed Workers Free limit while keeping full browser support.
 */
function stubClientOnlyInServer(): Plugin {
  const STUBS = new Set(["shiki", "mermaid", "pdfjs-dist"]);
  return {
    name: "folio-stub-client-only-in-server",
    enforce: "pre",
    resolveId(id) {
      const envName = this.environment?.name;
      if ((envName === "ssr" || envName === "rsc") && STUBS.has(id)) {
        return `\0folio-stub:${id}`;
      }
      if ((envName === "ssr" || envName === "rsc") && id.endsWith("/codemirror-setup")) {
        return "\0folio-stub-codemirror";
      }
      return null;
    },
    load(id) {
      if (id === "\0folio-stub-codemirror") {
        return "export function createJavaEditor() { throw new Error('client only'); }";
      }
      if (id.startsWith("\0folio-stub:")) {
        return "export default {}; export const codeToHtml = async () => ''; export const getDocument = () => { throw new Error('client only'); }; export const GlobalWorkerOptions = {};";
      }
      return null;
    },
  };
}

export default defineConfig({
  plugins: [
    stubClientOnlyInServer(),
    vinext(),
    cloudflare({
      viteEnvironment: {
        name: "rsc",
        childEnvironments: ["ssr"],
      },
    }),
  ],
});
