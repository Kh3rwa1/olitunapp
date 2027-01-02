// Makes dist/app.js, the single file that Canva asks for. With --serve, Canva
// can load the app from this computer while it is being worked on.
import { copyFileSync, writeFileSync } from "node:fs";
import * as esbuild from "esbuild";
import "./prepare.mjs";

const LIMIT = 5_000_000;
const serve = process.argv.includes("--serve");

const context = await esbuild.context({
  entryPoints: ["src/index.tsx"],
  outfile: "dist/app.js",
  bundle: true,
  minify: !serve,
  target: "es2022",
  define: {
    "process.env.NODE_ENV": serve ? '"development"' : '"production"',
  },
  loader: { ".woff2": "dataurl", ".svg": "dataurl", ".png": "dataurl" },
  legalComments: "eof",
  write: false,
  plugins: [
    {
      name: "one-file",
      setup: (build) =>
        build.onEnd(({ outputFiles = [] }) => {
          const text = (end) =>
            outputFiles.find(({ path }) => path.endsWith(end))?.text ?? "";
          const style = JSON.stringify(text(".css"));
          const app = `document.head.append(Object.assign(document.createElement("style"),{textContent:${style}}));\n${text(".js")}`;
          writeFileSync("dist/app.js", app);
          const size = Buffer.byteLength(app);
          console.log(`dist/app.js: ${(size / 1e6).toFixed(1)} MB of 5 MB`);
          if (!serve && size > LIMIT) throw new Error("Too large for Canva");
        }),
    },
  ],
});
if (serve) {
  await context.watch();
  await context.serve({ servedir: "dist", port: 8080 });
  console.log("http://localhost:8080/app.js");
} else {
  await context.rebuild();
  copyFileSync("src/messages_en.json", "dist/messages_en.json");
  await context.dispose();
}
