import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getCustomer } from '@/lib/customer-auth';
import { hashPassword, verifyPassword } from '@/lib/password';
const schema=z.object({current:z.string().min(1),next:z.string().min(8).max(128)});
export async function POST(req:Request){
 const c=await getCustomer();if(!c)return NextResponse.json({error:'Unauthorized'},{status:401});
 const p=schema.safeParse(await req.json().catch(()=>null));if(!p.success)return NextResponse.json({error:'New password must be 8–128 characters.'},{status:400});
 const latest=await prisma.customer.findUnique({where:{id:c.id},select:{passwordHash:true}});
 if(!latest?.passwordHash||!(await verifyPassword(p.data.current,latest.passwordHash)))return NextResponse.json({error:'Current password is incorrect, or no password has been set for this account.'},{status:400});
 await prisma.customer.update({where:{id:c.id},data:{passwordHash:await hashPassword(p.data.next)}});
 return NextResponse.json({ok:true});
}