import {NextRequest,NextResponse} from 'next/server';
const api=()=>process.env.API_INTERNAL_URL||'http://localhost:4000';
function sameOrigin(req:NextRequest){const origin=req.headers.get('origin');if(!origin)return true;try{return new URL(origin).host===req.headers.get('host');}catch{return false;}}
export async function POST(req:NextRequest){
 if(!sameOrigin(req))return NextResponse.json({message:'Invalid request origin'},{status:403});
 const body=await req.json().catch(()=>null);if(!body?.email)return NextResponse.json({message:'Email is required'},{status:400});
 const upstream=await fetch(api()+'/api/v1/auth/resend-verification',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({email:body.email}),cache:'no-store'});
 const data=await upstream.json().catch(()=>({message:'Verification service unavailable'}));return NextResponse.json(data,{status:upstream.status,headers:{'cache-control':'no-store'}});
}