'use client';
import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import { usePathname } from 'next/navigation';

export type Locale = 'en' | 'bn';
const translations: Record<string, [string, string]> = {
  'All Products':['All Products','সব পণ্য'],'New Arrivals':['New Arrivals','নতুন পণ্য'],'Track Order':['Track Order','অর্ডার ট্র্যাক করুন'],'About Us':['About Us','আমাদের সম্পর্কে'],
  'Secure Shopping':['Secure Shopping','নিরাপদ কেনাকাটা'],'Nationwide Delivery':['Nationwide Delivery','সারা দেশে ডেলিভারি'],'24/7 Support':['24/7 Support','২৪/৭ সহায়তা'],
  'Search':['Search','খুঁজুন'],'My Account':['My Account','আমার অ্যাকাউন্ট'],'Cart':['Cart','কার্ট'],'Shop':['Shop','কেনাকাটা'],'Information':['Information','তথ্য'],'Contact':['Contact','যোগাযোগ'],
  'Returns & Refunds':['Returns & Refunds','রিটার্ন ও রিফান্ড'],'Delivery Information':['Delivery Information','ডেলিভারি তথ্য'],'Privacy Policy':['Privacy Policy','গোপনীয়তা নীতি'],'Terms & Conditions':['Terms & Conditions','শর্তাবলি'],
  'All rights reserved.':['All rights reserved.','সর্বস্বত্ব সংরক্ষিত।'],'Cash on Delivery':['Cash on Delivery','ক্যাশ অন ডেলিভারি'],
  'Shopping Cart':['Shopping Cart','শপিং কার্ট'],'Your cart is empty':['Your cart is empty','আপনার কার্ট খালি'],'Add your favourite products to the cart.':['Add your favourite products to the cart.','আপনার পছন্দের পণ্য কার্টে যোগ করুন।'],'Start Shopping':['Start Shopping','কেনাকাটা শুরু করুন'],
  'Subtotal':['Subtotal','সাবটোটাল'],'Delivery charge will be added at checkout.':['Delivery charge will be added at checkout.','চেকআউটে ডেলিভারি চার্জ যোগ হবে।'],'Go to Checkout':['Go to Checkout','চেকআউটে যান'],'Loading…':['Loading…','লোড হচ্ছে…'],
  'No image':['No image','ছবি নেই'],'Sold out':['Sold out','স্টক শেষ'],'View details':['View details','বিস্তারিত দেখুন'],
  'WELCOME TO XEVRONA':['WELCOME TO XEVRONA','XEVRONA-তে স্বাগতম'],'Sign in or create account':['Sign in or create account','সাইন ইন করুন অথবা অ্যাকাউন্ট তৈরি করুন'],
  'Check your email':['Check your email','আপনার ইমেইল দেখুন'],'Additional verification':['Additional verification','অতিরিক্ত যাচাইকরণ'],
  'Email address':['Email address','ইমেইল ঠিকানা'],'Password':['Password','পাসওয়ার্ড'],'Your name':['Your name','আপনার নাম'],
  'Continue with Google':['Continue with Google','Google দিয়ে চালিয়ে যান'],'Continue with Facebook':['Continue with Facebook','Facebook দিয়ে চালিয়ে যান'],
  'Delivery Information':['Delivery Information','ডেলিভারির তথ্য'],'Delivery Area':['Delivery Area','ডেলিভারি এলাকা'],'Payment Method':['Payment Method','পেমেন্ট পদ্ধতি'],'Order Summary':['Order Summary','অর্ডারের সারাংশ'],
  'Inside Dhaka':['Inside Dhaka','ঢাকার ভিতরে'],'Outside Dhaka':['Outside Dhaka','ঢাকার বাইরে'],'Online Payment':['Online Payment','অনলাইন পেমেন্ট'],
  'Free':['Free','ফ্রি'],'Please wait…':['Please wait…','অপেক্ষা করুন…'],'Confirm Order':['Confirm Order','অর্ডার নিশ্চিত করুন'],'Go to Payment':['Go to Payment','পেমেন্টে যান'],
  'Saved delivery address':['Saved delivery address','সংরক্ষিত ডেলিভারি ঠিকানা'],'Your name *':['Your name *','আপনার নাম *'],'Mobile number * (01XXXXXXXXX)':['Mobile number * (01XXXXXXXXX)','মোবাইল নম্বর * (01XXXXXXXXX)'],'Email (optional, for order confirmation)':['Email (optional, for order confirmation)','ইমেইল (ঐচ্ছিক, অর্ডার নিশ্চিতকরণের জন্য)'],'District / Thana *':['District / Thana *','জেলা / থানা *'],'Full address (house, road, area) *':['Full address (house, road, area) *','সম্পূর্ণ ঠিকানা (বাড়ি, সড়ক, এলাকা) *'],'Order note (optional)':['Order note (optional)','অর্ডার নোট (ঐচ্ছিক)'],'Delivery Charge':['Delivery Charge','ডেলিভারি চার্জ'],'Cart is empty':['Cart is empty','কার্ট খালি'],'View Products':['View Products','পণ্য দেখুন'],'Quantity':['Quantity','পরিমাণ'],'Decrease quantity':['Decrease quantity','পরিমাণ কমান'],'Increase quantity':['Increase quantity','পরিমাণ বাড়ান'],'Remove':['Remove','সরান'],
  'OR CONTINUE WITH EMAIL':['OR CONTINUE WITH EMAIL','অথবা ইমেইল দিয়ে চালিয়ে যান'],'Sign in with password':['Sign in with password','পাসওয়ার্ড দিয়ে সাইন ইন'],'New customer? Create account with email code':['New customer? Create account with email code','নতুন গ্রাহক? ইমেইল কোড দিয়ে অ্যাকাউন্ট তৈরি করুন'],'Already have an account? Sign in':['Already have an account? Sign in','আগে থেকেই অ্যাকাউন্ট আছে? সাইন ইন করুন'],'Create account / Send email code':['Create account / Send email code','অ্যাকাউন্ট তৈরি / ইমেইল কোড পাঠান'],'Verify & Continue':['Verify & Continue','যাচাই করে চালিয়ে যান'],'Verify & Sign In':['Verify & Sign In','যাচাই করে সাইন ইন করুন'],'Back to sign in':['Back to sign in','সাইন ইন-এ ফিরে যান'] ,
};
type LocaleContextValue = { locale: Locale; setLocale: (locale: Locale) => void; t: (text: string) => string };
const LocaleContext = createContext<LocaleContextValue | null>(null);
export function LocaleProvider({ children }: { children: React.ReactNode }) {
  const pathname = usePathname() || '/';
  const customerArea = !/^\/(admin|super|superdomain)(\/|$)/.test(pathname);
  const [locale, setLocaleState] = useState<Locale>('en');
  useEffect(() => {
    try {
      const saved = window.localStorage.getItem('xevrona-locale');
      if (saved === 'bn' || saved === 'en') setLocaleState(saved);
    } catch {}
  }, []);
  useEffect(() => { document.documentElement.lang = customerArea ? locale : 'en'; }, [locale, customerArea]);
  const setLocale = useCallback((next: Locale) => {
    setLocaleState(next);
    try { window.localStorage.setItem('xevrona-locale', next); } catch {}
  }, []);
  const t = useCallback((value: string) => customerArea && locale === 'bn' ? (translations[value]?.[1] || value) : value, [customerArea, locale]);
  const value = useMemo(() => ({ locale: customerArea ? locale : 'en', setLocale, t }), [customerArea, locale, setLocale, t]);
  return <LocaleContext.Provider value={value}>{children}</LocaleContext.Provider>;
}
export function useLocale() {
  const value = useContext(LocaleContext);
  if (!value) throw new Error('useLocale must be used inside LocaleProvider');
  return value;
}
