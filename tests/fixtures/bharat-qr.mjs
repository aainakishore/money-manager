// Fictional EMV fields. Checksums independently generated with crc_hqx(..., 0xffff).
export function exampleQR(checksum, overrides={}) {
  const tag=(id,value)=>id+String(value.length).padStart(2,"0")+value;
  const aid=tag("00","A000000524");
  const account=aid+tag("01","test-store@example");
  const reference=aid+tag("01","order-demo")+tag("02","https://example.org/receipt");
  const fields=[["00","01"],["01","12"],["02","0000000000000000"],["26",account],["27",reference],
    ["52","5411"],["53","356"],["54","19.80"],["58","IN"],["59","Demo & Co"],["60","Pune"]];
  const body=fields.map(([id,defaultValue])=>{
    const value=Object.hasOwn(overrides,id)?overrides[id]:defaultValue;
    return value===null?"":tag(id,value);
  }).join("");
  return body+(overrides.extra||"")+"6304"+checksum;
}
