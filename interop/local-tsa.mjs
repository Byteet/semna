#!/usr/bin/env node
// A timestamp authority on this machine, so MoldSign's timestamp code can be exercised with no outside network.
import http from "node:http";
import { readFileSync, writeFileSync } from "node:fs";
import { execFileSync } from "node:child_process";

const dir = process.argv[2];
const server = http.createServer((request, response) => {
  const chunks = [];
  request.on("data", (c) => chunks.push(c));
  request.on("end", () => {
    writeFileSync(`${dir}/q.tsq`, Buffer.concat(chunks));
    execFileSync("openssl", ["ts", "-reply", "-config", `${dir}/tsa.cnf`, "-section", "tsa1", "-queryfile", `${dir}/q.tsq`, "-out", `${dir}/r.tsr`], { stdio: "ignore" });
    const body = readFileSync(`${dir}/r.tsr`);
    response.writeHead(200, { "Content-Type": "application/timestamp-reply", "Content-Length": body.length });
    response.end(body);
  });
});
server.listen(18999, "127.0.0.1");
setTimeout(() => process.exit(0), 30000);
