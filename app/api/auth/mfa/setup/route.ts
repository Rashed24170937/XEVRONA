import { NextResponse } from 'next/server';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { encryptSecret,newTotpSecret,totpUri } from '@/lib/mfa';
export async function POST(){const staff=await getStaff();if(!staff)return NextResponse.json({error:'Unauthorised'},{status:401});const secret=newTotpSecret();await prisma.staff.update({where:{id:staff.id},data:{totpPendingSecretEnc:encryptSecret(secret)}});return NextResponse.json({secret,otpauthUrl:totpUri(secret,staff.email)})}
