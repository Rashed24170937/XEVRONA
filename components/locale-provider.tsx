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
  'Continue with Google':['Continue with Google','Google দিয়ে চালিয়ে যান'],'Continue with Facebook':['Continue with Facebook','Facebook দিয়ে চালিয়ে যান'],'Delivery Area':['Delivery Area','ডেলিভারি এলাকা'],'Payment Method':['Payment Method','পেমেন্ট পদ্ধতি'],'Order Summary':['Order Summary','অর্ডারের সারাংশ'],
  'Inside Dhaka':['Inside Dhaka','ঢাকার ভিতরে'],'Outside Dhaka':['Outside Dhaka','ঢাকার বাইরে'],'Online Payment':['Online Payment','অনলাইন পেমেন্ট'],
  'Free':['Free','ফ্রি'],'Please wait…':['Please wait…','অপেক্ষা করুন…'],'Confirm Order':['Confirm Order','অর্ডার নিশ্চিত করুন'],'Go to Payment':['Go to Payment','পেমেন্টে যান'],
  'Saved delivery address':['Saved delivery address','সংরক্ষিত ডেলিভারি ঠিকানা'],'Your name *':['Your name *','আপনার নাম *'],'Mobile number * (01XXXXXXXXX)':['Mobile number * (01XXXXXXXXX)','মোবাইল নম্বর * (01XXXXXXXXX)'],'Email (optional, for order confirmation)':['Email (optional, for order confirmation)','ইমেইল (ঐচ্ছিক, অর্ডার নিশ্চিতকরণের জন্য)'],'District / Thana *':['District / Thana *','জেলা / থানা *'],'Full address (house, road, area) *':['Full address (house, road, area) *','সম্পূর্ণ ঠিকানা (বাড়ি, সড়ক, এলাকা) *'],'Order note (optional)':['Order note (optional)','অর্ডার নোট (ঐচ্ছিক)'],'Delivery Charge':['Delivery Charge','ডেলিভারি চার্জ'],'Cart is empty':['Cart is empty','কার্ট খালি'],'View Products':['View Products','পণ্য দেখুন'],'Quantity':['Quantity','পরিমাণ'],'Decrease quantity':['Decrease quantity','পরিমাণ কমান'],'Increase quantity':['Increase quantity','পরিমাণ বাড়ান'],'Remove':['Remove','সরান'],
  'OR CONTINUE WITH EMAIL':['OR CONTINUE WITH EMAIL','অথবা ইমেইল দিয়ে চালিয়ে যান'],'Sign in with password':['Sign in with password','পাসওয়ার্ড দিয়ে সাইন ইন'],'New customer? Create account with email code':['New customer? Create account with email code','নতুন গ্রাহক? ইমেইল কোড দিয়ে অ্যাকাউন্ট তৈরি করুন'],'Already have an account? Sign in':['Already have an account? Sign in','আগে থেকেই অ্যাকাউন্ট আছে? সাইন ইন করুন'],'Create account / Send email code':['Create account / Send email code','অ্যাকাউন্ট তৈরি / ইমেইল কোড পাঠান'],'Verify & Continue':['Verify & Continue','যাচাই করে চালিয়ে যান'],'Verify & Sign In':['Verify & Sign In','যাচাই করে সাইন ইন করুন'],'Back to sign in':['Back to sign in','সাইন ইন-এ ফিরে যান'] ,

  'Cash on Delivery':['Cash on Delivery','ক্যাশ অন ডেলিভারি'],'Secure Payment':['Secure Payment','নিরাপদ পেমেন্ট'],'Categories':['Categories','ক্যাটাগরি'],'Made for your taste':['Made for your taste','আপনার পছন্দের জন্য'],'Curated':['Curated','বিশেষভাবে বাছাইকৃত'],'Popular Products':['Popular Products','জনপ্রিয় পণ্য'],'View all →':['View all →','সব দেখুন →'],'No products have been added yet.':['No products have been added yet.','এখনো কোনো পণ্য যোগ করা হয়নি।'],'Our Promise':['Our Promise','আমাদের প্রতিশ্রুতি'],'No compromise on quality,':['No compromise on quality,','মানের সঙ্গে কোনো আপস নয়,'],'transparent on price.':['transparent on price.','দামে স্বচ্ছতা।'],'Every product is verified before it is listed. You get updates from order to delivery, and if anything goes wrong, we are here for you.':['Every product is verified before it is listed. You get updates from order to delivery, and if anything goes wrong, we are here for you.','প্রতিটি পণ্য তালিকাভুক্তির আগে যাচাই করা হয়। অর্ডার থেকে ডেলিভারি পর্যন্ত আপডেট পাবেন। কোনো সমস্যা হলে আমরা পাশে আছি।'],'Return Policy →':['Return Policy →','রিটার্ন নীতি →'],'Everything you need.':['Everything you need.','আপনার প্রয়োজনীয় সবকিছু।'],'All in one place.':['All in one place.','এক জায়গাতেই সব।'],'Discover fashion, electronics, beauty, toys and everyday essentials — all brought together at XEVRONA.':['Discover fashion, electronics, beauty, toys and everyday essentials — all brought together at XEVRONA.','ফ্যাশন, ইলেকট্রনিক্স, সৌন্দর্যপণ্য, খেলনা ও দৈনন্দিন প্রয়োজনীয় পণ্য—সব একসাথে XEVRONA-তে।'],'Explore':['Explore','ঘুরে দেখুন'],'FASHION':['FASHION','ফ্যাশন'],'ELECTRONICS':['ELECTRONICS','ইলেকট্রনিক্স'],'COSMETICS':['COSMETICS','কসমেটিকস'],'TOYS':['TOYS','খেলনা'],'FOOD & GROCERY':['FOOD & GROCERY','খাদ্য ও মুদি'],'XEVRONA EXCLUSIVE':['XEVRONA EXCLUSIVE','XEVRONA-এর বিশেষ সংগ্রহ'],'Track Your Order':['Track Your Order','আপনার অর্ডার ট্র্যাক করুন'],'Enter your order number and the mobile number you used to place the order.':['Enter your order number and the mobile number you used to place the order.','অর্ডার নম্বর এবং অর্ডার করার সময় ব্যবহৃত মোবাইল নম্বর দিন।'],'Order number (XV…)':['Order number (XV…)','অর্ডার নম্বর (XV…)'],'Mobile number':['Mobile number','মোবাইল নম্বর'],'Track':['Track','ট্র্যাক করুন'],'All Products':['All Products','সব পণ্য'],'Search products…':['Search products…','পণ্য খুঁজুন…'],'Newest first':['Newest first','নতুন আগে'],'Price: low to high':['Price: low to high','কম দাম থেকে বেশি'],'Price: high to low':['Price: high to low','বেশি দাম থেকে কম'],'Search':['Search','খুঁজুন'],'All':['All','সব'],'No products found.':['No products found.','কোনো পণ্য পাওয়া যায়নি।'],'Just Arrived.':['Just Arrived.','এইমাত্র এসেছে।'],'THE LATEST EDIT':['THE LATEST EDIT','সর্বশেষ সংযোজন'],'Fresh finds, newly added. Explore the latest arrivals at XEVRONA, selected to bring something new to your everyday.':['Fresh finds, newly added. Explore the latest arrivals at XEVRONA, selected to bring something new to your everyday.','নতুন যোগ হওয়া পণ্য আবিষ্কার করুন—প্রতিদিনের জীবনে নতুনত্ব আনতে XEVRONA-এর সর্বশেষ সংগ্রহ।'],'NEW SEASON · NEW DISCOVERIES':['NEW SEASON · NEW DISCOVERIES','নতুন মৌসুম · নতুন আবিষ্কার'],'Explore all products':['Explore all products','সব পণ্য দেখুন'],'FRESH TO XEVRONA':['FRESH TO XEVRONA','XEVRONA-তে নতুন'],'Only products added in the last 30 days.':['Only products added in the last 30 days.','শুধু গত ৩০ দিনে যোগ করা পণ্য।'],'NEW FINDS':['NEW FINDS','নতুন পণ্য'],'Something new is on its way.':['Something new is on its way.','নতুন কিছু আসছে।'],'There are no new arrivals just yet. Please check back soon.':['There are no new arrivals just yet. Please check back soon.','এখনো নতুন পণ্য যোগ হয়নি। পরে আবার দেখুন।'],'Too many attempts. Please wait 15 minutes and try again.':['Too many attempts. Please wait 15 minutes and try again.','অনেকবার চেষ্টা করা হয়েছে। ১৫ মিনিট অপেক্ষা করে আবার চেষ্টা করুন।'],'Enter a valid order number and mobile number.':['Enter a valid order number and mobile number.','সঠিক অর্ডার নম্বর ও মোবাইল নম্বর দিন।'],'Order number or mobile number did not match.':['Order number or mobile number did not match.','অর্ডার নম্বর অথবা মোবাইল নম্বর মেলেনি।']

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
