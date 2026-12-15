import { z } from 'zod';

export const checkoutSchema = z.object({
  acceptedTerms: z.literal(true, { error: 'Please accept the Terms & Conditions before placing your order.' }),
  items: z.array(z.object({ id: z.string(), variantId: z.string().optional(), qty: z.number().int().min(1).max(100) })).min(1).max(30),
  addressId: z.string().optional(),
  name: z.string().trim().min(2, 'Enter your name').max(80),
  phone: z.string().trim(),
  email: z.string().trim().email('Invalid email').optional().or(z.literal('')),
  address: z.string().trim().min(8, 'Enter the full address').max(300),
  district: z.string().trim().min(2, 'Enter the district').max(60),
  area: z.enum(['INSIDE_DHAKA', 'OUTSIDE_DHAKA']),
  note: z.string().trim().max(300).optional(),
  paymentMethod: z.enum(['COD', 'SSLCOMMERZ', 'BKASH', 'NAGAD']),
  trxId: z.string().trim().max(40).optional(),
  senderNumber: z.string().trim().max(20).optional(),
  website: z.string().optional(),
});

export type CheckoutInput = z.infer<typeof checkoutSchema>;
