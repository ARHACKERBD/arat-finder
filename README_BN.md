# শাহজাদপুর আড়ৎ খুঁজুন — শুরু করার ধাপ (শুধু মোবাইল দিয়ে)

## ধাপ ১: Firebase সেট করুন (ফ্রি)
1. মোবাইল ব্রাউজারে (ডেস্কটপ সাইট অন করে) console.firebase.google.com খুলুন, নতুন প্রজেক্ট বানান।
2. Build > Authentication > Email/Password চালু করুন।
3. Build > Firestore Database > Create database (production mode)। তারপর Rules ট্যাবে `firestore.rules` ফাইলের লেখা পেস্ট করে Publish করুন।
4. Build > Storage চালু করুন, Rules এ `storage.rules` এর লেখা পেস্ট করুন।
5. Project settings > Add app > Android। প্যাকেজ নাম লিখুন: `com.shahjadpur.aratfinder`।
6. সেখান থেকে apiKey, appId, messagingSenderId, projectId, storageBucket নিয়ে `lib/firebase_options.dart` এ বসান।

## ধাপ ২: Google Maps কী
Google Cloud Console > APIs > "Maps SDK for Android" চালু করে API key বানান। কী নিজের কাছে রাখুন, কোডে লিখবেন না।

## ধাপ ৩: GitHub এ আপলোড ও ক্লাউডে বিল্ড
1. github.com এ অ্যাকাউন্ট খুলে নতুন (Private) repository বানান।
2. ZIP খুলে সব ফাইল আপলোড করুন (`.github` ফোল্ডারসহ)।
3. Settings > Secrets and variables > Actions > New secret: নাম `MAPS_API_KEY`, মান আপনার Maps কী।
4. Actions ট্যাব > "Build Android" > Run workflow। ১০-১৫ মিনিট পর Artifacts থেকে `app-release.apk` ডাউনলোড করে ফোনে ইন্সটল করুন।
5. ভুল (error) এলে লগের লাল লেখা কপি করে আমাকে পাঠান, আমি ঠিক করে দেব।

## ধাপ ৪: অ্যাডমিন বানানো
অ্যাপে নিজে রেজিস্ট্রেশন করুন। তারপর Firebase Console > Firestore > users > আপনার ডকুমেন্টে `role` মান `admin` করে দিন। (অ্যাপ থেকে কেউ অ্যাডমিন হতে পারে না।)

## ধাপ ৫: Play Store (পরের ধাপে)
- Google Play Developer অ্যাকাউন্ট লাগবে (এককালীন ২৫ ডলার)।
- সাইন করা AAB-এর জন্য keystore বানিয়ে GitHub Secrets এ রাখতে হবে; আমি পরের ধাপে workflow যোগ করে দেব।
- `docs/privacy_policy_bn.md` ওয়েবে প্রকাশ করে লিংক দিতে হবে (GitHub Pages ফ্রি)।
- Play Console এ প্রথমে Internal/Closed testing (নতুন ব্যক্তিগত অ্যাকাউন্টে ১২ জন টেস্টার ১৪ দিন লাগতে পারে), তারপর Production।

## আছে / এখনো নেই
আছে: সার্চ, তালিকা, ম্যাপ, বিস্তারিত, ডিরেকশন, প্রিয়, অভিযোগ, মালিকের আড়ৎ যোগ (পিন+ছবি), মালামাল রেকর্ড, রসিদ, স্ট্যাটাস আপডেট, অ্যাডমিন (অনুমোদন/যাচাই/সংশোধন/মুছা), সিকিউরিটি রুলস।
এখনো নেই: অ্যাপ আইকন ও স্প্ল্যাশ স্ক্রিন, সাইন করা AAB, মালিকের নিজের আড়ৎ সম্পাদনা বাটন, PDF রসিদ।
