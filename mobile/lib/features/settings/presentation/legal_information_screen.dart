// ignore_for_file: deprecated_member_use

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';

enum LegalInformationKind { terms, privacy, licenses }

class LegalInformationScreen extends StatelessWidget {
  const LegalInformationScreen({
    required this.kind,
    required this.isBangla,
    super.key,
  });

  final LegalInformationKind kind;
  final bool isBangla;

  String _t(String en, String bn) => isBangla ? bn : en;

  @override
  Widget build(BuildContext context) {
    final title = switch (kind) {
      LegalInformationKind.terms => _t('Terms of Service', 'সেবার শর্তাবলি'),
      LegalInformationKind.privacy => _t('Privacy Policy', 'গোপনীয়তা নীতি'),
      LegalInformationKind.licenses =>
        _t('Open-source licenses', 'ওপেন-সোর্স লাইসেন্স'),
    };

    if (kind == LegalInformationKind.licenses) {
      return _LicenseInformationPage(isBangla: isBangla);
    }

    final sections = kind == LegalInformationKind.terms
        ? _terms(isBangla)
        : _privacy(isBangla);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.navy,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_user_outlined,
                      color: Colors.white, size: 28),
                  const SizedBox(height: 14),
                  Text('XEVRONA',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Colors.white70,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                          )),
                  const SizedBox(height: 8),
                  Text(title,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              )),
                  const SizedBox(height: 8),
                  Text(
                    _t(
                      'Official information for using the XEVRONA mobile app and services.',
                      'XEVRONA মোবাইল অ্যাপ ও সেবা ব্যবহারের আনুষ্ঠানিক তথ্য।',
                    ),
                    style: const TextStyle(color: Colors.white70, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _t('Last reviewed: 17 December 2026',
                        'সর্বশেষ পর্যালোচনা: ১৭ ডিসেম্বর ২০২৬'),
                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final section in sections)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(section.$1,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.navy,
                                  )),
                      const SizedBox(height: 8),
                      Text(section.$2,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    height: 1.6,
                                  )),
                    ],
                  ),
                ),
              ),
            if (kind == LegalInformationKind.privacy) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse('https://xevrona.shop/pages/privacy'),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new),
                label: Text(
                  _t(
                    'Open public Privacy Policy',
                    'অনলাইন গোপনীয়তা নীতি খুলুন',
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse('https://xevrona.shop/account-deletion'),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.delete_outline),
                label: Text(
                  _t(
                    'Account deletion information',
                    'অ্যাকাউন্ট মুছে ফেলার তথ্য',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              _t(
                'Questions? Contact support@xevrona.shop.',
                'প্রশ্ন থাকলে support@xevrona.shop ঠিকানায় যোগাযোগ করুন।',
              ),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

List<(String, String)> _terms(bool bn) => bn
    ? [
        (
          '১. XEVRONA সম্পর্কে',
          'XEVRONA একটি বহুবিভাগীয় ই-কমার্স সেবা। বর্তমানে পণ্য সরাসরি XEVRONA-এর পক্ষ থেকে বিক্রি করা হয়। ভবিষ্যতে তৃতীয় পক্ষের বিক্রেতা যুক্ত হলে তাদের জন্য অতিরিক্ত Marketplace ও Seller Terms প্রকাশ করা হবে।'
        ),
        (
          '২. শর্তে সম্মতি',
          'অ্যাপ ব্যবহার, অ্যাকাউন্ট তৈরি বা অর্ডার দেওয়ার মাধ্যমে আপনি এই শর্তাবলিতে সম্মত হন। প্রযোজ্য আইনে যে ভোক্তা-অধিকার বাদ দেওয়া যায় না, তা অক্ষুণ্ণ থাকবে।'
        ),
        (
          '৩. অ্যাকাউন্ট ও নিরাপত্তা',
          'সঠিক তথ্য দিন এবং পাসওয়ার্ড ও যাচাইকরণ কোড গোপন রাখুন। অননুমোদিত প্রবেশের সন্দেহ হলে দ্রুত আমাদের জানান।'
        ),
        (
          '৪. পণ্য ও প্রাপ্যতা',
          'পণ্যের বিবরণ, ছবি ও মজুতের তথ্য যথাসম্ভব নির্ভুল রাখার চেষ্টা করা হয়। স্ক্রিনভেদে রঙের পার্থক্য হতে পারে। কার্টে পণ্য রাখলেই সেটি সংরক্ষিত হয় না।'
        ),
        (
          '৫. মূল্য ও মুদ্রা',
          'পণ্যের মূল মূল্য বাংলাদেশি টাকা (BDT/৳) ভিত্তিক। ডেলিভারি চার্জ ও প্রযোজ্য অন্যান্য ফি অর্ডার নিশ্চিত করার আগে দেখানো হবে।'
        ),
        (
          '৬. অর্ডার গ্রহণ',
          'অর্ডার জমা দেওয়া ক্রয়ের প্রস্তাব। XEVRONA নিশ্চিত করলে অর্ডার গৃহীত হবে। পণ্য অনুপলব্ধতা, মূল্য-ত্রুটি, পেমেন্ট ব্যর্থতা, জালিয়াতির সন্দেহ বা ডেলিভারি সীমাবদ্ধতার কারণে অর্ডার বাতিল হতে পারে।'
        ),
        (
          '৭. পেমেন্ট',
          'Checkout-এ যে পেমেন্ট পদ্ধতি দেখানো হবে, সেটিই ব্যবহারযোগ্য। পেমেন্ট প্রদানকারী প্রতিষ্ঠানের নিজস্ব শর্ত প্রযোজ্য হতে পারে। অন্যের পেমেন্ট তথ্য অনুমতি ছাড়া ব্যবহার করবেন না।'
        ),
        (
          '৮. ডেলিভারি',
          'ডেলিভারির সময় ও চার্জ গন্তব্য, পণ্য এবং ডেলিভারি সেবার ওপর নির্ভর করে। সঠিক ও সম্পূর্ণ ঠিকানা দেওয়া আপনার দায়িত্ব।'
        ),
        (
          '৯. বাতিল, ফেরত ও রিফান্ড',
          'অর্ডার পাঠানোর আগে বাতিলের অনুরোধ করা যেতে পারে। ফেরত, বিনিময় ও রিফান্ডের ক্ষেত্রে XEVRONA ওয়েবসাইটে প্রকাশিত Returns & Refunds Policy এবং প্রযোজ্য আইন অনুসরণ করা হবে।'
        ),
        (
          '১০. গ্রহণযোগ্য ব্যবহার',
          'অবৈধ কাজ, প্রতারণামূলক অর্ডার, অন্যের পরিচয় ব্যবহার, অননুমোদিত প্রবেশ, ক্ষতিকর কোড বা অন্যের তথ্যের অপব্যবহার করা যাবে না।'
        ),
        (
          '১১. মেধাস্বত্ব',
          'XEVRONA-এর নিজস্ব ব্র্যান্ডিং, নকশা ও কনটেন্ট অনুমতি ছাড়া কপি বা বাণিজ্যিকভাবে ব্যবহার করা যাবে না। তৃতীয় পক্ষের ট্রেডমার্ক তাদের নিজস্ব মালিকানাধীন।'
        ),
        (
          '১২. সেবা প্রদানকারী',
          'হোস্টিং, নিরাপত্তা, পেমেন্ট, ডেলিভারি ও যোগাযোগের জন্য তৃতীয় পক্ষের সেবা ব্যবহৃত হতে পারে।'
        ),
        (
          '১৩. দায় ও বিরোধ',
          'প্রযোজ্য আইনে যতটুকু অনুমোদিত, ততটুকু সীমায় দায় প্রযোজ্য হবে। অভিযোগের জন্য প্রথমে support@xevrona.shop-এ যোগাযোগ করুন।'
        ),
        (
          '১৪. প্রযোজ্য আইন ও পরিবর্তন',
          'এই শর্তাবলি বাংলাদেশের আইন অনুসারে পরিচালিত হবে, তবে গ্রাহকের ক্ষেত্রে বাধ্যতামূলক স্থানীয় ভোক্তা-সুরক্ষা অধিকার অক্ষুণ্ণ থাকবে। প্রয়োজন হলে শর্তাবলি হালনাগাদ করা হবে।'
        ),
        ('১৫. যোগাযোগ', 'ইমেইল: support@xevrona.shop | ওয়েবসাইট: xevrona.shop'),
      ]
    : [
        (
          '1. About XEVRONA',
          'XEVRONA is a multi-category e-commerce service. Products are currently offered directly by XEVRONA. If independent sellers are introduced later, additional Marketplace and Seller Terms will be published before those services begin.'
        ),
        (
          '2. Acceptance',
          'By using the app, creating an account or placing an order, you agree to these terms. Mandatory consumer rights under applicable law are not waived.'
        ),
        (
          '3. Account and security',
          'Provide accurate information and keep passwords and verification codes confidential. Contact us promptly if you suspect unauthorized access.'
        ),
        (
          '4. Products and availability',
          'We make reasonable efforts to keep product descriptions, images and stock information accurate. Colours may vary by screen. Items in your cart are not reserved.'
        ),
        (
          '5. Prices and currency',
          'Product base prices are maintained in Bangladeshi Taka (BDT/৳). Delivery charges and applicable fees are shown before order confirmation.'
        ),
        (
          '6. Orders',
          'Submitting an order is an offer to purchase. It is accepted when XEVRONA confirms it. Orders may be declined for unavailability, obvious pricing errors, payment failure, suspected fraud or delivery restrictions.'
        ),
        (
          '7. Payments',
          'Only payment methods presented at checkout are available. Payment providers may apply their own terms. Do not use another person’s payment details without authorization.'
        ),
        (
          '8. Delivery',
          'Delivery times and charges depend on destination, product and delivery provider. You are responsible for providing a complete and accurate address.'
        ),
        (
          '9. Cancellation, returns and refunds',
          'You may request cancellation before dispatch where operationally possible. Returns, exchanges and refunds follow the Returns & Refunds Policy published on xevrona.shop and applicable law.'
        ),
        (
          '10. Acceptable use',
          'You must not use the app for unlawful activity, fraudulent orders, impersonation, unauthorized access, malicious code or misuse of another person’s information.'
        ),
        (
          '11. Intellectual property',
          'XEVRONA branding, design and original content may not be copied or commercially used without permission. Third-party marks remain the property of their respective owners.'
        ),
        (
          '12. Service providers',
          'Third-party providers may support hosting, security, payments, delivery and communications.'
        ),
        (
          '13. Liability and disputes',
          'Liability applies to the extent permitted by applicable law. Please contact support@xevrona.shop first so we can review complaints.'
        ),
        (
          '14. Governing law and changes',
          'These terms are governed by the laws of Bangladesh, subject to mandatory consumer protections that apply to you. We may update these terms when necessary.'
        ),
        ('15. Contact', 'Email: support@xevrona.shop | Website: xevrona.shop'),
      ];

List<(String, String)> _privacy(bool bn) => bn
    ? [
        (
          '১. কোন তথ্য ব্যবহৃত হয়',
          'অ্যাপ ব্যবহারের ধরন অনুযায়ী নাম, ইমেইল, ফোন নম্বর, অ্যাকাউন্ট তথ্য, ডেলিভারি ঠিকানা, অর্ডার ইতিহাস, সাপোর্ট বার্তা এবং নিরাপত্তা-সংক্রান্ত তথ্য প্রক্রিয়া হতে পারে।'
        ),
        (
          '২. অ্যাপের অনুমতি ও ডিভাইস তথ্য',
          'আপনি সংশ্লিষ্ট সুবিধা ব্যবহার করলে অ্যাপ নোটিফিকেশন অনুমতি এবং ঠিকানা পূরণে আপনার অনুরোধে ডিভাইসের লোকেশন ব্যবহার করতে পারে। প্রোফাইল বা সংশ্লিষ্ট সুবিধায় ছবি নির্বাচন করলে নির্বাচিত ছবিও প্রক্রিয়া হতে পারে। অনুমতি না দিলে সংশ্লিষ্ট সুবিধা সীমিত হতে পারে।'
        ),
        (
          '৩. পুশ নোটিফিকেশন',
          'পুশ নোটিফিকেশন চালু করলে এই ডিভাইসের Firebase Cloud Messaging টোকেন অ্যাকাউন্টের সঙ্গে যুক্ত করে অর্ডার-সংক্রান্ত নোটিফিকেশন পাঠাতে ব্যবহার করা হয়। সেটিংস থেকে নোটিফিকেশন বন্ধ করতে পারবেন; Android-এর সিস্টেম সেটিংস থেকেও অনুমতি নিয়ন্ত্রণ করা যায়।'
        ),
        (
          '৪. স্থানীয় পছন্দ',
          'ভাষা, ডার্ক মোড, ফন্ট, সাউন্ড ও ভাইব্রেশনের মতো কিছু পছন্দ ডিভাইসে সংরক্ষিত থাকে।'
        ),
        (
          '৫. তথ্য ব্যবহারের উদ্দেশ্য',
          'অ্যাকাউন্ট পরিচালনা, অর্ডার ও ডেলিভারি সম্পন্ন, গ্রাহক সহায়তা, নিরাপত্তা, অপব্যবহার প্রতিরোধ, সেবা উন্নয়ন এবং আইনি দায়িত্ব পালনে প্রয়োজনীয় তথ্য ব্যবহার করা হয়।'
        ),
        (
          '৬. তথ্য শেয়ার',
          'পেমেন্ট, ডেলিভারি, হোস্টিং, প্রমাণীকরণ, নিরাপত্তা ও সাপোর্ট প্রদানকারী প্রতিষ্ঠানের সঙ্গে প্রয়োজনীয় তথ্য সীমিতভাবে শেয়ার হতে পারে। আইনগত বাধ্যবাধকতা থাকলেও তথ্য প্রকাশ করা হতে পারে।'
        ),
        (
          '৭. পেমেন্ট তথ্য',
          'পেমেন্ট পদ্ধতি অনুযায়ী পেমেন্ট প্রদানকারী প্রতিষ্ঠান পেমেন্ট তথ্য প্রক্রিয়া করে। পূর্ণ কার্ড নম্বর, পাসওয়ার্ড বা OTP সাপোর্টে পাঠাবেন না।'
        ),
        (
          '৮. সংরক্ষণ ও নিরাপত্তা',
          'অর্ডার, অ্যাকাউন্ট, বিরোধ, নিরাপত্তা ও আইনি প্রয়োজন মেটাতে যতদিন যুক্তিসঙ্গতভাবে দরকার তথ্য রাখা হয়। যুক্তিসঙ্গত নিরাপত্তা ব্যবস্থা নেওয়া হলেও কোনো অনলাইন ব্যবস্থা সম্পূর্ণ ঝুঁকিমুক্ত নয়।'
        ),
        (
          '৯. আপনার অধিকার ও অনুরোধ',
          'পরিচয় যাচাই সাপেক্ষে তথ্য দেখা, সংশোধন বা মুছে ফেলার অনুরোধ করতে support@xevrona.shop-এ যোগাযোগ করুন। আইন অনুযায়ী কিছু অর্ডার বা লেনদেনের রেকর্ড রাখা প্রয়োজন হতে পারে।'
        ),
        (
          '১০. অ্যাকাউন্ট মুছে ফেলা',
          'অ্যাপের Settings → Account & Security → Delete Account থেকে নিবন্ধিত ইমেইলে পাঠানো যাচাইকরণ কোড দিয়ে স্থায়ীভাবে অ্যাকাউন্ট মুছে ফেলার অনুরোধ নিশ্চিত করতে পারবেন। অর্ডার ও পেমেন্টের কিছু রেকর্ড আইনগত, হিসাবরক্ষণ বা বিরোধ নিষ্পত্তির প্রয়োজনে রাখা হতে পারে; খোলা অর্ডার সম্পন্ন হওয়া পর্যন্ত প্রয়োজনীয় ডেলিভারি তথ্যও রাখা হতে পারে। বিস্তারিত: xevrona.shop/account-deletion।'
        ),
        (
          '১১. শিশু ও আন্তর্জাতিক প্রক্রিয়াকরণ',
          'অ্যাপ শিশুদের স্বাধীনভাবে ব্যক্তিগত তথ্য দেওয়ার জন্য তৈরি নয়। হোস্টিং বা সেবা প্রদানকারীর অবস্থানের কারণে তথ্য অন্য দেশেও প্রক্রিয়া হতে পারে।'
        ),
        (
          '১২. নীতিমালা পরিবর্তন ও যোগাযোগ',
          'সেবা বা আইনি প্রয়োজন বদলালে এই নীতি হালনাগাদ হতে পারে। প্রশ্ন বা গোপনীয়তা-সংক্রান্ত অনুরোধ: support@xevrona.shop।'
        ),
      ]
    : [
        (
          '1. Information we handle',
          'Depending on how you use the app, information may include your name, email address, phone number, account details, delivery addresses, order history, support messages and security-related records.'
        ),
        (
          '2. App permissions and device information',
          'If you use the relevant feature, the app may request notification permission and, when you ask to use location for an address, access the device location. If you choose an image for a profile or related feature, that selected image may be processed. Denying a permission may limit the related feature.'
        ),
        (
          '3. Push notifications',
          'When enabled, this device’s Firebase Cloud Messaging token is associated with your account to deliver order-related notifications. You can turn push notifications off in app settings or manage permission through Android settings.'
        ),
        (
          '4. Local preferences',
          'Some preferences, such as language, dark mode, font size, sound and vibration, are stored on your device.'
        ),
        (
          '5. How information is used',
          'Relevant information is used to manage accounts, process orders and delivery, provide support, protect the service, prevent misuse, improve the app and meet legal obligations.'
        ),
        (
          '6. Sharing and service providers',
          'Necessary information may be shared with providers supporting payments, delivery, hosting, authentication, security and customer support, or where disclosure is required by law.'
        ),
        (
          '7. Payment information',
          'Payment information is handled according to the selected payment method and its provider. Do not send full card details, passwords or one-time codes to customer support.'
        ),
        (
          '8. Retention and security',
          'Information is retained as reasonably necessary for orders, account administration, disputes, security and legal obligations. Reasonable safeguards are used, but no online system can be guaranteed completely secure.'
        ),
        (
          '9. Your choices and requests',
          'You may request access to, correction of or deletion of personal information by contacting support@xevrona.shop, subject to identity checks and records that must be retained by law.'
        ),
        (
          '10. Account deletion',
          'You can permanently delete your customer account in the app: Settings → Account & Security → Delete Account. Confirm the request with the verification code sent to your registered email. Some order and payment records may be retained where required for legal, accounting or dispute purposes; minimum delivery details may remain until an open order is fulfilled. Details: xevrona.shop/account-deletion.'
        ),
        (
          '11. Children and international processing',
          'The app is not designed for children to independently submit personal information. Information may be processed in countries where our hosting or service providers operate.'
        ),
        (
          '12. Changes and contact',
          'This policy may be updated as services or legal requirements change. For privacy questions or requests, contact support@xevrona.shop.'
        ),
      ];

class _LicenseInformationPage extends StatelessWidget {
  const _LicenseInformationPage({required this.isBangla});

  final bool isBangla;

  @override
  Widget build(BuildContext context) {
    final future = LicenseRegistry.licenses.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(isBangla ? 'লাইসেন্স তথ্য' : 'License Information'),
      ),
      body: FutureBuilder<List<LicenseEntry>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data ?? const <LicenseEntry>[];
          final packages = <String>{};
          for (final entry in entries) {
            packages.addAll(entry.packages);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.navy,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.fact_check_outlined,
                        color: Colors.white, size: 28),
                    const SizedBox(height: 12),
                    Text('XEVRONA',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            )),
                    const SizedBox(height: 6),
                    Text(
                      isBangla
                          ? 'এই অ্যাপে ব্যবহৃত Flutter ও অন্যান্য ওপেন-সোর্স সফটওয়্যারের লাইসেন্স নোটিশ।'
                          : 'License notices for Flutter and other open-source software used by this app.',
                      style:
                          const TextStyle(color: Colors.white70, height: 1.5),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isBangla
                          ? '${packages.length}টি প্যাকেজ · ${entries.length}টি লাইসেন্স নোটিশ'
                          : '${packages.length} packages · ${entries.length} license notices',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < entries.length; i++)
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 9),
                  child: ExpansionTile(
                    leading: const Icon(Icons.code, color: AppTheme.navy),
                    title: Text(
                      entries[i].packages.join(', '),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isBangla
                          ? 'লাইসেন্সের সম্পূর্ণ লেখা দেখুন'
                          : 'View full license text',
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: SelectableText(
                          entries[i].paragraphs.join('\n\n'),
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    height: 1.45,
                                    fontFamily: 'monospace',
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                isBangla
                    ? 'এই তালিকা অ্যাপের Flutter License Registry থেকে তৈরি হয়। প্যাকেজ বা বিল্ড পরিবর্তিত হলে তালিকার সংখ্যাও পরিবর্তিত হতে পারে।'
                    : 'This list is generated from Flutter’s License Registry. Package and build changes may change the number of entries.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(height: 1.5),
              ),
            ],
          );
        },
      ),
    );
  }
}
