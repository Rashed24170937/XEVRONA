import { NextResponse } from 'next/server';
import { randomUUID } from 'crypto';
import { DeleteObjectCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { prisma } from '@/lib/prisma';
import { getCustomer } from '@/lib/customer-auth';

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';
const endpoint = process.env.NEON_STORAGE_ENDPOINT!;
const bucket = process.env.NEON_STORAGE_BUCKET!;
const client = new S3Client({
  region: process.env.NEON_STORAGE_REGION || 'ap-southeast-1',
  endpoint,
  forcePathStyle: true,
  credentials: {
    accessKeyId: process.env.NEON_STORAGE_ACCESS_KEY_ID!,
    secretAccessKey: process.env.NEON_STORAGE_SECRET_ACCESS_KEY!,
  },
});
const allowed = new Map([['image/jpeg','jpg'],['image/png','png'],['image/webp','webp']]);
function configured(){return Boolean(endpoint&&bucket&&process.env.NEON_STORAGE_ACCESS_KEY_ID&&process.env.NEON_STORAGE_SECRET_ACCESS_KEY);}
function keyFromUrl(value:string|null){if(!value)return null;try{const u=new URL(value);const prefix='/'+bucket+'/';const i=u.pathname.indexOf(prefix);return i<0?null:decodeURIComponent(u.pathname.slice(i+prefix.length));}catch{return null;}}
export async function POST(req:Request){
 const customer=await getCustomer();if(!customer)return NextResponse.json({error:'Unauthorized'},{status:401});
 if(!configured())return NextResponse.json({error:'Photo storage is not configured.'},{status:503});
 try{
  const form=await req.formData();const file=form.get('photo');
  if(!(file instanceof File))return NextResponse.json({error:'Choose a profile photo.'},{status:400});
  const ext=allowed.get(file.type);if(!ext)return NextResponse.json({error:'Only JPG, PNG and WebP images are supported.'},{status:415});
  if(file.size<1||file.size>5*1024*1024)return NextResponse.json({error:'Image must be 5 MB or smaller.'},{status:413});
  const key='customers/'+customer.id+'/avatar-'+randomUUID()+'.'+ext;
  const bytes=Buffer.from(await file.arrayBuffer());
  await client.send(new PutObjectCommand({Bucket:bucket,Key:key,Body:bytes,ContentType:file.type,CacheControl:'public, max-age=31536000, immutable'}));
  const image=endpoint.replace(/\/$/,'')+'/'+bucket+'/'+key.split('/').map(encodeURIComponent).join('/');
  await prisma.customer.update({where:{id:customer.id},data:{image}});
  const oldKey=keyFromUrl(customer.image);
  if(oldKey&&oldKey!==key){try{await client.send(new DeleteObjectCommand({Bucket:bucket,Key:oldKey}));}catch{}}
  return NextResponse.json({ok:true,image});
 }catch(error){console.error('Customer profile photo upload failed',error);return NextResponse.json({error:'Could not upload the photo. Please try again.'},{status:500});}
}
export async function DELETE(){
 const customer=await getCustomer();if(!customer)return NextResponse.json({error:'Unauthorized'},{status:401});
 if(!configured())return NextResponse.json({error:'Photo storage is not configured.'},{status:503});
 try{const key=keyFromUrl(customer.image);if(key)await client.send(new DeleteObjectCommand({Bucket:bucket,Key:key}));await prisma.customer.update({where:{id:customer.id},data:{image:null}});return NextResponse.json({ok:true});}
 catch(error){console.error('Customer profile photo removal failed',error);return NextResponse.json({error:'Could not remove the photo. Please try again.'},{status:500});}
}