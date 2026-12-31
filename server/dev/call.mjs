import {Client} from "@modelcontextprotocol/sdk/client/index.js";import {StdioClientTransport} from "@modelcontextprotocol/sdk/client/stdio.js";
const c=new Client({name:"x",version:"1"});await c.connect(new StdioClientTransport({command:"node",args:["server/src/index.ts"],env:{...process.env}}));
const [,,name,args='{}']=process.argv;
for(let i=0;name.startsWith("studio")&&i<15&&!JSON.parse((await c.callTool({name:"studio_status",arguments:{}})).content[0].text).studios.some(s=>s.mode===(JSON.parse(args).mode==="Client"?"Server":"Edit")&&[undefined,s.id,s.place].includes(JSON.parse(args).studio));i++)await new Promise(r=>setTimeout(r,500));
const r=await c.callTool({name,arguments:JSON.parse(args)},undefined,{timeout:120000});
for(const x of r.content){if(x.type==="image"){(await import("node:fs")).writeFileSync(process.env.OUT??(await import("node:os")).devNull,Buffer.from(x.data,"base64"));console.log("image")}else console.log(x.text)}
await c.close()
