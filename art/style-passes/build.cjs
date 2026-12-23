// Run with Node and sharp. All the type and shapes are outlined in the generated SVG.
const fs=require('fs'), sharp=require('sharp')
const palettes={
 2:['#afffff','#23faff','#048afe','#1844ce','#081a70','#aaefff'],
 3:['#ffe6ff','#ff90ff','#b93dff','#6a24cc','#290c73','#efbbff'],
 4:['#fffbab','#ffdc26','#ff8711','#ea3508','#761031','#ffdf84']
}
const numerals={
 2:'M-91 -59 Q-79 -112 -4 -112 C58 -112 94 -88 94 -42 C94 -2 65 18 35 34 L-11 58 H87 Q94 58 94 66 V99 Q94 108 84 108 H-83 Q-94 108 -94 98 V76 Q-94 50 -63 27 C-16 -7 25 -15 25 -42 Q25 -61 -3 -61 Q-27 -61 -36 -40 Q-38 -36 -44 -38 L-86 -50 Q-94 -52 -91 -59Z',
 3:'M-92 -62 Q-77 -112 -2 -112 Q90 -112 90 -51 Q90 -17 52 -6 Q97 2 97 45 Q97 112 -5 112 Q-82 112 -99 54 Q-101 46 -92 44 L-45 36 Q-39 35 -36 42 Q-28 62 -4 62 Q26 62 26 41 Q26 18 -14 22 L-25 23 Q-32 24 -32 18 V-18 Q-32 -23 -26 -23 L-16 -23 Q21 -22 21 -43 Q21 -62 -5 -62 Q-24 -62 -33 -46 Q-35 -40 -42 -42 L-87 -53 Q-95 -55 -92 -62Z',
 4:'M-103 12 L-4 -105 Q0 -110 6 -110 H66 Q74 -110 74 -101 V19 H95 Q102 19 102 27 V62 Q102 69 96 69 H74 V101 Q74 108 66 108 H18 Q11 108 11 101 V69 H-99 Q-107 69 -107 61 V22 Q-107 16 -103 12 Z M-47 19 H11 V-51 Z'
}
const ink='#090e31', white='#ffffff'
const chars={
 S:[32,'M30 7Q22 1 15 1Q2 1 2 11Q2 18 16 20Q30 23 30 30Q30 40 16 40Q6 40 1 34'],
 T:[34,'M1 2H33M17 2V39'],
 Y:[34,'M1 2L17 22L33 2M17 22V39'],
 L:[28,'M2 2V39H27'],
 E:[28,'M27 2H2V39H27M2 20H23'],
 O:[35,'M18 1 C40 1 40 40 18 40 C-4 40 -4 1 18 1Z']
}
function label(){
 let x=0,paths=''
 for (let c of 'STYLE SLOT') {
  if(c===' '){x+=19;continue}
  let [w,d]=chars[c];paths+='<path d="'+d+'" transform="translate('+x+')"/>';x+=w+16
 }
 return '<g transform="translate(249 356) scale(.686 .908) skewX(-9) translate('+(-(x-16)/2+3)+')"><g stroke="#030726" stroke-width="19">'+paths+'</g><g stroke="url(#letters)" stroke-width="12.3">'+paths+'</g></g>'
}
function repeat(n,cb){return Array.from({length:n},(_,k)=>cb(k)).join('')}
function grad(id,stops,rad=false){let tag=rad?'radialGradient':'linearGradient'
 return '<'+tag+' id="'+id+'" '+(rad===true?'cx=".4" cy=".27" r=".76"':rad==='center'?'cx=".5" cy=".47" r=".57"':'x1="0" y1="0" x2="0" y2="1"')+'>'+stops.map(([x,c])=>'<stop offset="'+x+'" stop-color="'+c+'"/>').join('')+'</'+tag+'>'}
function spark(x,y,r,skew=0){
 return '<g transform="translate('+x+' '+y+') scale('+r/20+') rotate('+skew+')"><path fill="white" d="M0 -24C2 -5 5 -3 20 0C6 3 3 5 0 24C-2 6 -5 3 -20 0C-5 -3 -3 -6 0 -24Z"/><circle r="4" fill="white"/></g>'
}
function balloon(x,y,rotate,scale,color){
 return '<g transform="translate('+x+' '+y+') rotate('+rotate+') scale('+scale+')">'+
 '<path d="M0 59L-7 73Q0 76 7 73Z" fill="url(#'+color+')" stroke="'+ink+'" stroke-width="9"/>'+
 '<path d="M0 61 C-24 61 -54 22 -54 -10 C-54 -78 54 -78 54 -10 C54 23 26 61 0 61Z" fill="url(#'+color+')" stroke="'+ink+'" stroke-width="7"/>'+
 '<path d="M-49 -10 C-47 -62 35 -72 46 -17 Q20 -60 -19 -43 Q-40 -34 -49 -10" fill="#ffffff" opacity=".42"/>'+
 '<ellipse cx="-21" cy="-33" rx="13" ry="7" fill="white" transform="rotate(-31 -21 -33)"/><ellipse cx="-35" cy="-17" rx="4.5" ry="6" fill="white" opacity=".9"/><ellipse cx="35" cy="-3" rx="4" ry="12" fill="white" opacity=".26"/>'+
 '<path d="M-23 41 Q1 73 27 36 Q-1 62 -23 41Z" fill="white" opacity=".26"/></g>'
}
function draw(n) {
 const [ice,bright,mid,lo,deep,base]=palettes[n]
 const defs=grad('rim',[[0,white],[.13,ice],[.31,bright],[.39,ice],[.49,white],[.525,mid],[.72,lo],[.92,mid],[1,bright]])+
 grad('bg',[[0,ice],[.44,bright],[.72,mid],[.93,lo],[1,deep]],'center')+
 grad('type',[[0,white],[.43,white],[.45,'#f6fcff'],[.87,base],[1,white]])+
 grad('letters',[[0,white],[1,base]])+
 grad('bar',[[0,deep],[.04,'#28326a'],[.42,'#19234e'],[.43,'#11173b'],[.97,'#070c24'],[1,lo]])+
 grad('berry',[[0,'#ffcfca'],[.36,'#ff4658'],[.66,'#f20640'],[.87,'#920221'],[1,'#ff447c']],true)+
 grad('sky',[[0,'#deffff'],[.33,'#31d7ff'],[.65,'#1377f6'],[.86,'#2221b2'],[1,'#49abff']],true)+
 grad('gold',[[0,'#fffed6'],[.38,'#ffdc28'],[.77,'#ff8a00'],[.9,'#e44800'],[1,'#ffca53']],true)
 const badge='<circle cx="256" cy="256" r="254" fill="'+ink+'"/><circle cx="256" cy="256" r="243" fill="url(#rim)"/><circle cx="256" cy="256" r="226" fill="url(#bg)" stroke="'+ink+'" stroke-width="9"/>'+
 '<g transform="translate(256 256)">'+repeat(19,i=>'<path d="M0 0 L-22 -220 L19 -220 Z" transform="rotate('+i*360/19+')" fill="#fff" opacity="'+(i%2?.14:.21)+'"/>')+
 repeat(47,i=>repeat(6,j=>'<circle r="'+(4.6-j*.68)+'" cx="0" cy="'+(-215+11*j)+'" fill="'+deep+'" opacity=".25" transform="rotate('+((i+j%2*.5)*360/47)+')"/>'))+
 '<circle r="219" stroke="'+ice+'" stroke-width="4" opacity=".86"/><circle r="235" stroke="white" opacity=".26" stroke-width="4" stroke-dasharray="188 190" transform="rotate(16)"/></g>'+
 '<path d="M53 313Q137 374 224 326T461 316Q430 416 256 439Q97 438 53 313" fill="'+lo+'" opacity=".5"/>'
 const motif='<g transform="rotate(-6 139 213)">'+
 '<path d="M83 234 Q105 279 163 334 M143 189 Q132 259 163 334 M181 224 Q150 290 163 334" stroke="'+ink+'" stroke-width="11"/>'+
 '<path d="M83 234 Q105 279 163 334 M143 189 Q132 259 163 334 M181 224 Q150 290 163 334" stroke="#fff49d" stroke-width="4"/>'+
 balloon(96,204,-12,.83,'gold')+balloon(170,209,16,.87,'sky')+balloon(142,149,-6,1.02,'berry')+'</g>'
 const digit='<g transform="translate(307 198) skewX(-9)">'+
 [[21,33,ink,ink],[5,33,ink,ink],[11,18,deep,deep],[3,13,bright,bright],[1,8,ink,ink],[0,1,'url(#type)','url(#type)']].map(([y,w,c,s])=>'<path d="'+numerals[n]+'" fill-rule="evenodd" fill="'+c+'" stroke="'+s+'" stroke-width="'+w+'" transform="translate(0 '+y+')"/>').join('')+
 '</g>'
 const ribbon='M81 353L102 332H427L411 398L390 419H76L69 412Z'
 const caption='<g transform="rotate(-3 256 376)"><path d="'+ribbon+'" stroke="'+ink+'" stroke-width="17" fill="'+ink+'" transform="translate(0 8)"/><path d="'+ribbon+'" fill="url(#bar)" stroke="'+ink+'" stroke-width="17"/><path d="'+ribbon+'" stroke="'+bright+'" stroke-width="6"/><path d="M88 354L104 336H420" stroke="'+ice+'" stroke-width="3"/>'+label()+'</g>'
 return '<svg width="512" height="512" viewBox="0 0 512 512" xmlns="http://www.w3.org/2000/svg" fill="none" stroke-linejoin="round" stroke-linecap="round"><defs>'+defs+'</defs>'+badge+motif+digit+caption+spark(235,81,20,10)+spark(211,73,6)+spark(113,291,12,7)+spark(135,302,5)+spark(431,249,14)+spark(424,319,17,5)+spark(79,412,11)+'<g transform="translate(256 453)">'+[-1,0,1].map(i=>'<path transform="translate('+i*24+' 0) scale('+(i===0?1:.6)+')" d="M0 -12 L4 -4 13 -3 6 3 8 12 0 8 -8 12 -6 3 -13 -3 -4 -4Z" fill="'+ice+'" stroke="'+ink+'" stroke-width="2"/>').join('')+'</g></svg>'
}
async function run(){
 for(const n of [2,3,4]){
  const svg=draw(n)
  fs.writeFileSync('Slot'+n+'.svg',svg)
  await sharp(Buffer.from(svg),{density:288}).resize(512,512).png().toFile('Slot'+n+'.png')
 }
}
if (require.main === module) run()
module.exports={chars,grad,ink,white,spark,repeat,draw}
