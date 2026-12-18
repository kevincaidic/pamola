// Original procedural botanical study. CC0. It is intentionally not a species model.
// Produces a self-contained glTF 2.0 binary with baked geometry and no external files.
const fs = require('fs');
const path = require('path');
const preview = process.argv.includes('--preview');
const sides = preview ? 6 : 10;
const meshes = Array.from({length: 4}, () => ({p: [], n: []}));
const sub = (a,b) => a.map((x,i) => x-b[i]);
const cross = (a,b) => [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const norm = a => { const d=Math.hypot(...a)||1; return a.map(x=>x/d); };
function triangle(m,a,b,c) { const n=norm(cross(sub(b,a),sub(c,a))); meshes[m].p.push(...a,...b,...c); meshes[m].n.push(...n,...n,...n); }
function cylinder(a,b,r,m=2) {
  const axis=norm(sub(b,a)), u=norm(cross(axis,Math.abs(axis[1])>.9?[1,0,0]:[0,1,0])), v=cross(axis,u);
  const point=(p,angle)=>p.map((x,k)=>x+r*(u[k]*Math.cos(angle)+v[k]*Math.sin(angle)));
  for(let i=0;i<sides;i++){const t=i*2*Math.PI/sides,s=(i+1)*2*Math.PI/sides; triangle(m,point(a,t),point(a,s),point(b,s));triangle(m,point(a,t),point(b,s),point(b,t));}
}
function leaf(origin,azimuth,elevation,length,width,m) {
  const direction=[Math.cos(azimuth)*Math.cos(elevation),Math.sin(elevation),Math.sin(azimuth)*Math.cos(elevation)];
  const side=[-Math.sin(azimuth),0,Math.cos(azimuth)];
  function p(t,s,lower=false){const breadth=Math.pow(Math.sin(Math.PI*t),.85)*width;
    return origin.map((x,k)=>x+direction[k]*t*length+side[k]*s*breadth+(k===1?Math.sin(Math.PI*t)*(.06-.09*s*s)+(lower?-.018:0):0));}
  const lengthSegments = preview ? 5 : 14, widthSegments = preview ? 2 : 8;
  for(let i=0;i<lengthSegments;i++)for(let j=0;j<widthSegments;j++) {
    const t=i/lengthSegments,tt=(i+1)/lengthSegments,s=j*2/widthSegments-1,ss=(j+1)*2/widthSegments-1;
    triangle(m,p(t,s),p(tt,s),p(tt,ss)); triangle(m,p(t,s),p(tt,ss),p(t,ss));
    triangle(m,p(t,ss,true),p(tt,ss,true),p(tt,s,true)); triangle(m,p(t,ss,true),p(tt,s,true),p(t,s,true));
  }
  const veinSegments = preview ? 3 : 12;
  for(let i=0;i<veinSegments;i++)cylinder(p(i/veinSegments,0),p((i+1)/veinSegments,0),.007,3);
  if (!preview) for(let i=2;i<10;i+=2)for(const sign of [-1,1])cylinder(p(i/12,0),p((i+1.7)/12,sign*.82),.0035,3);
}
cylinder([0,-1.15,0],[0,1.05,0],.027);
for(let level=0;level<5;level++)for(let side=0;side<2;side++){
  const y=-.7+level*.36, angle=level*1.38+side*Math.PI;
  const tip=[Math.cos(angle)*.2,y+.12,Math.sin(angle)*.2];
  cylinder([0,y,0],tip,.012);
  leaf(tip,angle,.23+level*.035,.85-level*.09,.22-level*.013,(level+side)%2);
}
leaf([0,1.02,0],.7,.9,.44,.12,1);
const binary=[], views=[], accessors=[], primitives=[];
let offset=0;
function floats(values) {
  const data=Buffer.alloc(values.length*4);values.forEach((x,i)=>data.writeFloatLE(x,i*4));binary.push(data);
  const view=views.length;views.push({buffer:0,byteOffset:offset,byteLength:data.length,target:34962});offset+=data.length;
  const mins=[Infinity,Infinity,Infinity], maxs=[-Infinity,-Infinity,-Infinity];
  values.forEach((x,i)=>{mins[i%3]=Math.min(mins[i%3],x);maxs[i%3]=Math.max(maxs[i%3],x);});
  const index=accessors.length;accessors.push({bufferView:view,componentType:5126,count:values.length/3,type:'VEC3',min:mins,max:maxs});return index;
}
meshes.forEach((mesh,material)=>primitives.push({attributes:{POSITION:floats(mesh.p),NORMAL:floats(mesh.n)},material,mode:4}));
const colors=[[.20,.42,.26,1],[.37,.58,.33,1],[.31,.39,.20,1],[.58,.66,.36,1]];
const gltf={asset:{version:'2.0',generator:'PALOMA original demo study'},scene:0,scenes:[{nodes:[0]}],nodes:[{mesh:0}],meshes:[{name:'Generic botanical study — demo only',primitives}],materials:colors.map(baseColorFactor=>({doubleSided:true,pbrMetallicRoughness:{baseColorFactor,metallicFactor:0,roughnessFactor:.9}})),buffers:[{byteLength:offset}],bufferViews:views,accessors};
let json=Buffer.from(JSON.stringify(gltf));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)]);
const bin=Buffer.concat(binary), header=Buffer.alloc(12), jh=Buffer.alloc(8),bh=Buffer.alloc(8);
header.writeUInt32LE(0x46546c67);header.writeUInt32LE(2,4);header.writeUInt32LE(12+8+json.length+8+bin.length,8);
jh.writeUInt32LE(json.length);jh.writeUInt32LE(0x4e4f534a,4);bh.writeUInt32LE(bin.length);bh.writeUInt32LE(0x004e4942,4);
const output=path.join(__dirname, preview ? '../assets/models/botanical-preview.glb' : '../assets/models/botanical-demo.glb');fs.mkdirSync(path.dirname(output),{recursive:true});fs.writeFileSync(output,Buffer.concat([header,jh,json,bh,bin]));
console.log(`Generated ${output} (${primitives.length} materials, ${bin.length} geometry bytes)`);
