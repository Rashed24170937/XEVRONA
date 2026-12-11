import { prisma } from './prisma';

export async function audit(actor: string, action: string, detail?: string) {
  try {
    await prisma.auditLog.create({ data: { actor, action, detail } });
  } catch (e) {
    console.error('audit failed', e);
  }
}
