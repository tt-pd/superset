const o=Bun.gc;let n=0,t=0;Bun.gc=(f)=>{const s=performance.now();const r=o(f);t+=performance.now()-s;n++;return r};process.on("exit",()=>console.error(`GCSTAT count=${n} ms=${t.toFixed(0)}`));
