import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  const email = process.env.SUPER_ADMIN_EMAIL?.trim().toLowerCase();
  if (email) {
    await prisma.staff.upsert({
      where: { email },
      update: { role: 'SUPER_ADMIN', active: true },
      create: { email, name: process.env.SUPER_ADMIN_NAME || 'Owner', role: 'SUPER_ADMIN' },
    });
    console.log(`✔ Super admin ready: ${email}`);
  } else {
    console.log('! SUPER_ADMIN_EMAIL is not set, super admin was not created');
  }

  if (process.env.SEED_DEMO === 'true' && (await prisma.product.count()) === 0) {
    const cats = await Promise.all(
      [
        ['Electronics', 'electronics', 'photo-1505740420928-5e560c06d30c'],
        ['Watches', 'watches', 'photo-1523275335684-37898b6baf30'],
        ['Fashion', 'fashion', 'photo-1584917865442-de89df76afd3'],
        ['Home & Lifestyle', 'home', 'photo-1507473885765-e6ed057f782c'],
      ].map(([name, slug, img]) =>
        prisma.category.create({ data: { name, slug, image: `https://images.unsplash.com/${img}?w=900&q=85` } }),
      ),
    );
    const img = (id: string) => `https://images.unsplash.com/${id}?w=1400&q=85`;
    await prisma.product.createMany({
      data: [
        { name: 'Aero One Wireless Headphones', slug: 'aero-one-headphones', price: 6500, comparePrice: 7900, stock: 25, badge: 'Bestseller', featured: true, categoryId: cats[0].id, images: [img('photo-1505740420928-5e560c06d30c')], description: 'Premium wireless headphones built for noise cancellation and all-day comfort.' },
        { name: 'Arc Minimal Chronograph Watch', slug: 'arc-minimal-watch', price: 4800, stock: 14, badge: 'New', featured: true, categoryId: cats[1].id, images: [img('photo-1523275335684-37898b6baf30')], description: 'A classic, elegant watch design that suits everyday wear.' },
        { name: 'Forma Leather Tote Bag', slug: 'forma-leather-tote', price: 3900, stock: 9, featured: true, categoryId: cats[2].id, images: [img('photo-1584917865442-de89df76afd3')], description: 'A stylish carry-all bag with clean lines and plenty of space.' },
        { name: 'Studio Table Lamp', slug: 'studio-sculpt-lamp', price: 2400, comparePrice: 2990, stock: 18, badge: 'Offer', featured: true, categoryId: cats[3].id, images: [img('photo-1507473885765-e6ed057f782c')], description: 'This sculptural lamp brings warm light and a distinct mood to your room.' },
        { name: 'Terra Travel Essentials Set', slug: 'terra-travel-set', price: 1800, stock: 30, categoryId: cats[3].id, images: [img('photo-1553062407-98eeb64c6a62')], description: 'A neatly organized set of travel essentials.' },
        { name: 'Kinetic Everyday Runner', slug: 'kinetic-runner', price: 3200, stock: 20, badge: 'Trending', featured: true, categoryId: cats[2].id, images: [img('photo-1542291026-7eec264c27ff')], description: 'Comfortable shoes with light cushioning and a confident look.' },
      ],
    });
    console.log('✔ Demo categories and products added (delete them later from admin)');
  }
}

main().catch((e) => { console.error(e); process.exit(1); }).finally(() => prisma.$disconnect());
