// Menambah atau melepas server Blender MCP di .mcp.json. Dipanggil setup.ps1 setelah pemilik setuju.
import { readFileSync, writeFileSync } from "node:fs";

const root = new URL("../../", import.meta.url);
const file = new URL(".mcp.json", root);
const config = JSON.parse(readFileSync(file, "utf8"));
const { blenderMcp } = JSON.parse(readFileSync(new URL("toolchain.json", root), "utf8"));
if (process.argv[2] === "on") {
  config.mcpServers.blender = {
    command: "uvx",
    args: ["--exclude-newer", blenderMcp.resolvedBefore, "--from", blenderMcp.package, "mcp-for-blender"],
    env: { BLENDER_MCP_SAFE_MODE: "1", DISABLE_TELEMETRY: "true", BLENDERMCP_NO_UPDATE_CHECK: "1" },
  };
} else delete config.mcpServers.blender;
writeFileSync(file, JSON.stringify(config, null, 2) + "\n");
