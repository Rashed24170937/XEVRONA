import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getCustomer } from '@/lib/customer-auth';
const schema=z.object({
 name:z.string().trim().min(1).max(80), phone:z.string().trim().max(30).nullable().optional(),
 gender:z.enum(['Female','Male','Prefer not to say']).nullable().optional(), dateOfBirth:z.string().nullable().optional(),
 shippingAddress:z.string().trim().max(500).nullable().optional(), shippingCity:z.string().trim().max(100).nullable().optional(),
 shippingPostalCode:z.string().trim().max(20).nullable().optional(), shippingCountry:z.string().trim().max(100).nullable().optional()
});
export async function GET(){const c=await getCustomer();if(!c)return NextResponse.json({error:'Unauthorized'},{status:401});return NextResponse.json({image:c.image});}
export async function PATCH(req:Request){
 if(!isTrustedSameOrigin(req))return NextResponse.json({error:'Invalid request origin.'},{status:403});
 const c=await getCustomer();if(!c)return NextResponse.json({error:'Unauthorized'},{status:401});
 const p=schema.safeParse(await req.json().catch(()=>null));if(!p.success)return NextResponse.json({error:'Please check your profile details.'},{status:400});
 const d=p.data;await prisma.customer.update({where:{id:c.id},data:{name:d.name,phone:d.phone||null,gender:d.gender||null,dateOfBirth:d.dateOfBirth?new Date(d.dateOfBirth):null,shippingAddress:d.shippingAddress||null,shippingCity:d.shippingCity||null,shippingPostalCode:d.shippingPostalCode||null,shippingCountry:d.shippingCountry||null}});
 return NextResponse.json({ok:true});
}