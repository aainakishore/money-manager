// ─── Colour tokens ────────────────────────────────────────────────────────────
const TEAL  = "#00C9A7";
const PURP  = "#7C5CF0";
const RED   = "#EF4444";
const ORG   = "#F97316";
const PINK  = "#EC4899";
const GREEN = "#34D399";
const CYAN  = "#06B6D4";
const VIO   = "#8B5CF6";

// ─── Category registry ────────────────────────────────────────────────────────
// Each category: { id, name, emoji, color }
// id = the key stored in transactions (backward-compatible with old data)
// name = display label
const BUILTIN_CATEGORIES = [
  { id: "Bills",         name: "Bills",          emoji: "🧾", color: RED   },
  { id: "Food",          name: "Food & Dining",  emoji: "🍔", color: ORG   },
  { id: "Groceries",     name: "Groceries",      emoji: "🛒", color: TEAL  },
  { id: "Shopping",      name: "Shopping",       emoji: "🛍️", color: PURP  },
  { id: "Beauty",        name: "Beauty",         emoji: "💄", color: PINK  },
  { id: "Supplements",   name: "Supplements",    emoji: "💊", color: GREEN },
  { id: "Clothing",      name: "Clothing",       emoji: "👕", color: "#6366F1" },
  { id: "Transport",     name: "Transport",      emoji: "🚗", color: CYAN  },
  { id: "Subscriptions", name: "Subscriptions",  emoji: "📺", color: VIO   },
  { id: "Electronics",   name: "Electronics",    emoji: "📱", color: "#38BDF8" },
  { id: "Travel",        name: "Travel",         emoji: "✈️", color: "#F59E0B" },
  { id: "Entertainment", name: "Entertainment",  emoji: "🎮", color: "#A78BFA" },
  { id: "Medical",       name: "Medical",        emoji: "🏥", color: "#FB7185" },
  { id: "Education",     name: "Education",      emoji: "📚", color: "#60A5FA" },
  { id: "Fitness",       name: "Fitness",        emoji: "💪", color: "#4ADE80" },
  { id: "Other",         name: "Other",          emoji: "📦", color: "#94A3B8" },
];

const INDIA_TAXONOMY = [{"id":"Groceries","name":"Groceries & staples","emoji":"🛒","subs":["Fresh fruits","Leafy greens","Vegetables","Potatoes & roots","Rice & millets","Atta & flour","Dal & pulses","Dry beans & legumes","Milk","Curd & yogurt","Paneer & cheese","Eggs","Chicken","Mutton & meat","Fish & seafood","Cooking oil & ghee","Spices & masala","Salt & sugar","Dry fruits & nuts","Seeds","Tea & coffee supplies","Bread & bakery","Breakfast cereals","Snacks & namkeen","Pickles & chutneys","Papad & fryums","Sauces & condiments","Frozen food","Ready-to-cook","Beverages & juices","Water & packaged drinks","Organic produce","Sweets & mithai","Kirana supplies"]},{"id":"Food","name":"Food, dining & delivery","emoji":"🍽️","subs":["Swiggy orders","Zomato orders","Restaurant meals","Dhaba & highway food","Street food & chaat","South Indian breakfast","North Indian meals","Thali & mess","Tiffin service","Office canteen","Cafe & coffee","Bakery & desserts","Pizza & burgers","Biryani & pulao","Momos & rolls","Ice cream","Buffet","Takeaway","Delivery fees","Food court","Celebration meals"]},{"id":"Shopping","name":"General shopping","emoji":"🛍️","subs":["Amazon orders","Flipkart orders","Meesho orders","Department store","Local market","Bags & wallets","Watches","Accessories","Gifts & novelty","Stationery","Kitchen gadgets","Storage organisers","Home decor","Craft supplies","Imported goods","Online marketplace","Miscellaneous shopping"]},{"id":"Beauty","name":"Beauty & personal care","emoji":"💄","subs":["Face cleanser","Moisturiser","Sunscreen","Serums & actives","Toner & essence","Face masks","Makeup","Lip care","Hair shampoo","Conditioner","Hair oil","Hair treatments","Body wash & soap","Deodorant & perfume","Oral care","Menstrual care","Hair removal","Salon & haircut","Spa & massage","Nail care","Beauty devices","Personal hygiene"]},{"id":"Supplements","name":"Nutrition & supplements","emoji":"💊","subs":["Whey & plant protein","Creatine","Vitamins","Minerals","Omega 3","Probiotics","Collagen","Electrolytes","Ayurvedic supplements","Sports nutrition","Nutrition bars","Fiber supplements","Medical nutrition"]},{"id":"Clothing","name":"Clothing & footwear","emoji":"👕","subs":["Sarees","Salwar suits","Kurtas & kurtis","Lehengas","Ethnic wear","Western tops","T-shirts","Jeans & trousers","Dresses","Formal wear","Activewear","Innerwear","Sleepwear","Winterwear","Rainwear","Shoes & sneakers","Sandals & slippers","Tailoring & alterations","Fabric & dress material","School uniforms","Laundry & dry cleaning"]},{"id":"Bills","name":"Utilities & bills","emoji":"🧾","subs":["Electricity","Piped gas","LPG cylinder","Water bill","Internet & broadband","Mobile prepaid","Mobile postpaid","DTH & cable","Municipal charges","Society maintenance","Waste collection","Generator charges","Credit card bill","EMI payment","Late fees","Utility recharge"]},{"id":"Transport","name":"Transport & commuting","emoji":"🚗","subs":["Petrol","Diesel","CNG","EV charging","Ola & Uber","Rapido","Auto rickshaw","Local bus","BEST & city buses","Metro","Local train","Shared taxi","Office commute","FASTag & toll","Parking","Car rental","Bike rental","Cycle rental","Driver charges","Traffic challan"]},{"id":"Subscriptions","name":"Subscriptions & memberships","emoji":"📺","subs":["Netflix","Prime Video","JioHotstar","SonyLIV","ZEE5","Spotify & music","YouTube Premium","Cloud storage","AI subscriptions","Software licences","News subscriptions","Gaming subscriptions","Shopping memberships","Professional memberships","App subscriptions"]},{"id":"Electronics","name":"Electronics & technology","emoji":"📱","subs":["Mobile phones","Laptop & Mac","Desktop PC","Tablet","Smartwatch","Earbuds & headphones","Chargers & cables","Power banks","Storage drives","Monitor","Keyboard & mouse","Networking","Camera & accessories","TV & audio","Computer repair","Mobile repair","Electronics warranty"]},{"id":"Travel","name":"Travel & holidays","emoji":"✈️","subs":["Domestic flights","International flights","IRCTC train tickets","Tatkal booking","Intercity bus","Hotels","Homestays","Resorts","Travel packages","Visa fees","Passport fees","Travel insurance","Sightseeing","Airport transfers","Luggage","Travel SIM","Foreign exchange","Pilgrimage travel"]},{"id":"Entertainment","name":"Entertainment & hobbies","emoji":"🎬","subs":["Cinema & multiplex","OTT rentals","Concerts","Comedy shows","Theatre","Sports tickets","Amusement parks","Museum & galleries","Gaming","Board games","Books & comics","Music instruments","Art supplies","Photography","Hobby classes","Events & festivals"]},{"id":"Medical","name":"Healthcare & pharmacy","emoji":"🏥","subs":["Doctor consultation","Specialist consultation","Dental","Eye care & glasses","Medicines & pharmacy","Diagnostic tests","Blood tests","Imaging","Hospital admission","Surgery","Physiotherapy","Mental healthcare","Vaccinations","Menstrual healthcare","Pregnancy & maternity","Medical devices","Ambulance","Health checkup","Ayurveda & homeopathy"]},{"id":"Education","name":"Education & career","emoji":"📚","subs":["School fees","College fees","Tuition & coaching","JEE & NEET coaching","UPSC & competitive exams","Exam fees","Online courses","Certifications","Textbooks","Study material","Library fees","School transport","Coding courses","Interview preparation","Conference fees","Workshops","Professional training","Hostel fees"]},{"id":"Fitness","name":"Fitness & sports","emoji":"🏋️","subs":["Gym membership","Personal trainer","Yoga","Pilates","Swimming","Badminton","Cricket","Football","Tennis","Running events","Fitness equipment","Sports shoes","Sportswear","Sports coaching","Physio recovery"]},{"id":"Housing","name":"Housing & property","emoji":"🏠","subs":["Monthly rent","Security deposit","Brokerage","Home loan EMI","Property registration","Stamp duty","Property tax","PG accommodation","Flat sharing","Moving & packers","Interior renovation","Painting","Plumbing","Electrical repairs","Pest control","Carpentry","Appliance repairs","Home maintenance"]},{"id":"Household","name":"Household & home essentials","emoji":"🧹","subs":["Laundry detergent","Dishwashing","Floor cleaner","Toilet cleaner","Cleaning tools","Tissues & paper","Garbage bags","Water purifier","Cookware","Kitchen utensils","Bedsheets & towels","Furniture","Mattress","Curtains","Home appliances","Light bulbs","Batteries","Mosquito repellent","Gardening","Household consumables"]},{"id":"Domestic Help","name":"Domestic help & services","emoji":"🧺","subs":["Maid salary","Cook salary","Driver salary","Nanny salary","Housekeeping","Gardener","Security guard","Ironing service","Laundry service","Deep cleaning","Home salon","Appliance servicing","Delivery tips"]},{"id":"Vehicle","name":"Vehicle ownership","emoji":"🛵","subs":["Two-wheeler purchase","Car purchase","Vehicle EMI","Vehicle insurance","Servicing","Tyres","Battery","Engine oil","Spare parts","Car wash","PUC certificate","Road tax","Registration","Accessories","Dashcam","Roadside assistance"]},{"id":"Insurance","name":"Insurance & protection","emoji":"🛡️","subs":["Health insurance","Term life insurance","Life insurance","Motor insurance","Home insurance","Travel insurance","Personal accident insurance","Premium top-up","Insurance renewal"]},{"id":"Taxes","name":"Taxes & government","emoji":"🏛️","subs":["Income tax","Advance tax","TDS adjustments","GST payment","Professional tax","Municipal tax","ITR filing fees","CA fees","PAN services","Aadhaar services","RTO fees","Government application fees","Court fees","Legal documentation"]},{"id":"Finance","name":"Banking & financial charges","emoji":"₹","subs":["Bank fees","ATM fees","Credit card annual fee","Card interest","Loan interest","Personal loan EMI","Education loan EMI","BNPL instalments","Processing fee","Penalty & bounce fee","Forex markup","Demat charges","Brokerage charges","UPI merchant fees","Cash withdrawal review"]},{"id":"Family","name":"Family & dependants","emoji":"👪","subs":["Parents support","Sibling support","Child allowance","Childcare","Daycare","Baby food","Diapers","Baby clothes","School supplies","Elder care","Family medical support","Domestic remittance","Family celebrations","Family shared expenses"]},{"id":"Pets","name":"Pets & animals","emoji":"🐾","subs":["Pet food","Vet consultation","Vaccines","Pet medicine","Grooming","Pet accessories","Boarding","Training","Litter & hygiene","Animal rescue support"]},{"id":"Festivals","name":"Festivals & religious","emoji":"🪔","subs":["Diwali","Holi","Ganesh Chaturthi","Navratri & Dussehra","Durga Puja","Onam","Pongal & Makar Sankranti","Ugadi & Gudi Padwa","Raksha Bandhan","Eid","Christmas","Baisakhi","Janmashtami","Puja samagri","Temple offerings","Prasad","Pandit & rituals","Festive decorations","Fireworks","Religious donations"]},{"id":"Gifts","name":"Gifts & occasions","emoji":"🎁","subs":["Birthday gifts","Wedding gifts","Shagun & envelopes","Anniversary gifts","Housewarming","Baby shower","Return gifts","Corporate gifts","Flowers","Greeting cards","Gift wrapping","Wedding expenses","Engagement","Party decorations","Catering","Event photography"]},{"id":"Charity","name":"Charity & community","emoji":"🤝","subs":["NGO donation","Temple donation","Zakat & sadaqah","Gurudwara seva","Crowdfunding","Animal welfare","Disaster relief","Education sponsorship","Community contribution","Blood donation camp"]},{"id":"Work","name":"Work & business","emoji":"💼","subs":["Office meals","Work travel","Work equipment","Coworking","Professional software","Domain & hosting","Office stationery","Courier","Business registration","Accounting services","Client meetings","Freelance expenses","Reimbursable expenses","Uniform & workwear"]},{"id":"Jewellery","name":"Jewellery & valuables","emoji":"💍","subs":["Gold jewellery","Silver jewellery","Diamond jewellery","Imitation jewellery","Gold coins","Silver coins","Making charges","Jewellery repairs","Locker rent"]},{"id":"Digital Services","name":"Digital & communications","emoji":"🌐","subs":["Mobile apps","App Store purchases","Google Play purchases","Domain renewals","Web hosting","VPN","Password manager","Online storage","Digital downloads","Printing & scanning","Cyber cafe","Courier & postage"]},{"id":"Agriculture","name":"Garden, farm & rural","emoji":"🌱","subs":["Seeds & saplings","Soil & compost","Fertiliser","Garden tools","Nursery plants","Watering equipment","Farm supplies","Livestock feed","Farm labour","Irrigation"]},{"id":"Services","name":"Professional & personal services","emoji":"🛠️","subs":["Legal consultation","CA consultation","Document notarisation","Photocopies","Passport photos","Locksmith","Shoe repair","Watch repair","Courier services","Local repair shop","Service tips"]},{"id":"Other","name":"Other & needs review","emoji":"📦","subs":["Unclassified purchase","Cash expense","Unidentified merchant","Unknown payment","Refund review","Reimbursement review","Transfer review","One-off expense"]}];
const INDIA_KEYWORDS = [["Medical","Medicines & pharmacy",["pharmacy","chemist","apollo pharmacy","tata 1mg","netmeds","medplus"]],["Medical","Diagnostic tests",["diagnostic","pathology","thyrocare","healthians"]],["Medical","Doctor consultation",["doctor consultation","doctor fees","clinic consultation"]],["Medical","Dental",["dentist","dental clinic"]],["Education","JEE & NEET coaching",["jee coaching","neet coaching"]],["Education","UPSC & competitive exams",["upsc","ssc exam","bank exam"]],["Education","Exam fees",["exam fee","exam fees"]],["Education","Online courses",["udemy","coursera","unacademy","online course"]],["Education","School fees",["school fee","school fees"]],["Bills","Electricity",["electricity","mseb","msedcl","bescom","tata power","adani electricity"]],["Bills","LPG cylinder",["lpg cylinder","indane","bharat gas","hp gas"]],["Bills","Mobile prepaid",["prepaid recharge","jio recharge","airtel recharge","vi recharge"]],["Bills","Internet & broadband",["broadband","jiofiber","airtel xstream"]],["Bills","Society maintenance",["society maintenance","maintenance society"]],["Housing","Monthly rent",["house rent","flat rent","monthly rent","rent"]],["Housing","Security deposit",["security deposit"]],["Housing","Home loan EMI",["home loan emi"]],["Transport","FASTag & toll",["fastag","toll plaza","toll"]],["Transport","Auto rickshaw",["auto rickshaw","autorickshaw"]],["Transport","Rapido",["rapido"]],["Transport","Ola & Uber",["ola cab","uber","ola ride"]],["Transport","Metro",["metro ticket","metro card"]],["Transport","Petrol",["petrol"]],["Transport","Diesel",["diesel"]],["Transport","CNG",["cng"]],["Travel","IRCTC train tickets",["irctc","railway ticket","train ticket"]],["Travel","Tatkal booking",["tatkal"]],["Travel","Domestic flights",["indigo flight","air india flight","flight ticket"]],["Travel","Hotels",["hotel booking","hotel stay","oyo room"]],["Vehicle","PUC certificate",["puc certificate","pollution certificate"]],["Vehicle","Servicing",["car service","bike service","vehicle service"]],["Insurance","Health insurance",["health insurance","mediclaim"]],["Insurance","Term life insurance",["term insurance","term life"]],["Taxes","Income tax",["income tax","advance tax"]],["Taxes","ITR filing fees",["itr filing","income tax return"]],["Finance","Credit card annual fee",["credit card annual fee","card annual fee"]],["Finance","Demat charges",["demat charges","demat fee"]],["Finance","Personal loan EMI",["personal loan emi"]],["Domestic Help","Maid salary",["maid salary","maid payment","house help"]],["Domestic Help","Cook salary",["cook salary","cook payment"]],["Domestic Help","Driver salary",["driver salary"]],["Household","Laundry detergent",["laundry detergent","washing powder","surf excel","ariel detergent"]],["Household","Dishwashing",["dishwash","dishwashing","vim bar"]],["Household","Floor cleaner",["floor cleaner","lizol"]],["Household","Water purifier",["water purifier","aquaguard"]],["Festivals","Ganesh Chaturthi",["ganesh chaturthi","ganpati"]],["Festivals","Puja samagri",["puja samagri","pooja samagri","agarbatti","incense sticks","camphor"]],["Festivals","Diwali",["diwali","deepavali"]],["Festivals","Raksha Bandhan",["rakhi","raksha bandhan"]],["Gifts","Shagun & envelopes",["shagun","sagan envelope"]],["Gifts","Wedding gifts",["wedding gift"]],["Charity","NGO donation",["ngo donation","charity donation"]],["Pets","Pet food",["pet food","dog food","cat food","pedigree dog"]],["Family","Diapers",["diaper","diapers","pampers"]],["Family","Baby food",["baby food","cerelac"]],["Fitness","Gym membership",["gym membership","gym fees","cult fit"]],["Fitness","Personal trainer",["personal trainer"]],["Electronics","Mobile phones",["mobile phone","iphone","smartphone"]],["Electronics","Laptop & Mac",["macbook","laptop"]],["Electronics","Chargers & cables",["phone charger","usb cable","charging cable"]],["Subscriptions","AI subscriptions",["chatgpt plus","claude pro","gemini advanced"]],["Digital Services","Domain renewals",["domain renewal","domain registration"]],["Work","Coworking",["coworking"]],["Jewellery","Gold jewellery",["gold jewellery","gold necklace","gold ring"]],["Clothing","Sarees",["saree","sari"]],["Clothing","Kurtas & kurtis",["kurta","kurti"]],["Clothing","Lehengas",["lehenga"]],["Clothing","Tailoring & alterations",["tailor","alteration"]],["Beauty","Menstrual care",["sanitary pad","tampon","menstrual cup"]],["Beauty","Sunscreen",["sunscreen","sunblock"]],["Beauty","Serums & actives",["face serum","vitamin c serum","niacinamide serum"]],["Supplements","Whey & plant protein",["whey protein","plant protein","protein powder"]],["Supplements","Creatine",["creatine"]],["Groceries","Fresh fruits",["persimmon","amarphal","avocado","mango","banana","papaya","guava","pomegranate","chikoo","sitaphal","jamun","litchi","orange","watermelon"]],["Groceries","Leafy greens",["palak","methi leaves","spinach","amaranth leaves"]],["Groceries","Vegetables",["lauki","bhindi","okra","tinda","karela","brinjal","baingan","sahjan","drumstick","broccoli","capsicum","cabbage"]],["Groceries","Rice & millets",["basmati rice","sona masoori","black rice","ragi","jowar","bajra","rice"]],["Groceries","Atta & flour",["atta","besan","maida","sooji","rava"]],["Groceries","Dal & pulses",["toor dal","moong dal","masoor dal","chana dal","urad dal","dal"]],["Groceries","Dry beans & legumes",["rajma","kabuli chana","black chana","soya chunks"]],["Groceries","Milk",["milk","doodh"]],["Groceries","Curd & yogurt",["curd","dahi","yogurt","yoghurt"]],["Groceries","Eggs",["egg","eggs"]],["Groceries","Cooking oil & ghee",["ghee","mustard oil","olive oil","groundnut oil"]],["Groceries","Spices & masala",["garam masala","jeera","haldi","hing","ajwain"]],["Groceries","Snacks & namkeen",["namkeen","bhujia","khakhra","chivda"]],["Groceries","Papad & fryums",["papad","fryums"]],["Groceries","Pickles & chutneys",["achar","pickle","chutney"]],["Food","Biryani & pulao",["biryani","pulao"]],["Food","Street food & chaat",["pani puri","vada pav","bhel puri","chaat"]],["Food","South Indian breakfast",["idli","dosa","uttapam"]],["Food","Thali & mess",["thali","mess fee"]],["Food","Tiffin service",["tiffin service"]],["Food","Swiggy orders",["swiggy"]],["Food","Zomato orders",["zomato"]]];
for (const group of INDIA_TAXONOMY) {
 const existing=BUILTIN_CATEGORIES.find(c=>c.id===group.id);
 if(existing){existing.name=group.name;existing.subs=group.subs;}
 else BUILTIN_CATEGORIES.push({...group,color:"#64748B"});
}
function suggestedDetail(text){
 const normalized=" "+String(text??"").toLowerCase().replace(/[^a-z0-9]+/g," ").trim()+" ";
 for(const [category,subcategory,words] of INDIA_KEYWORDS)if(words.some(w=>normalized.includes(" "+w+" ")))return {category,subcategory};
 return null;
}
const EMOJI_PALETTE = [
  "🏠","🌿","⚽","🎓","💻","🎸","🐾","🌊","🎨","🔧",
  "💼","🎪","🚀","🍕","🍜","🎁","🎵","🎬","🌍","⭐",
  "🎯","🎲","🌺","🦋","🍀","🔑","💡","🎤","🦁","🔥",
  "❄️","💧","🌈","🏆","💎","🌸","🎭","🧲","🧸","🌙"
];

const COLOR_PALETTE_CUSTOM = [
  "#EF4444","#F97316","#F59E0B","#EAB308",
  "#84CC16","#22C55E","#14B8A6","#06B6D4",
  "#3B82F6","#6366F1","#8B5CF6","#A855F7",
  "#EC4899","#F43F5E","#64748B","#94A3B8"
];

function loadCustomCategories() {
  try { return JSON.parse(localStorage.getItem("moneylens.custom_cats") ?? "[]"); }
  catch { return []; }
}

function saveCustomCategory(cat) {
  const existing = loadCustomCategories();
  if (!existing.find(c => c.id === cat.id)) {
    localStorage.setItem("moneylens.custom_cats", JSON.stringify([...existing, cat]));
  }
}

function merchantKey(value){return String(value??"").trim().toLowerCase().replace(/\s+/g," ");}
function readPersonalization(){
 const raw=localStorage.getItem("moneylens.personalization.v1");
 if(raw===null)return {icons:[],subs:[]};
 const p=JSON.parse(raw);
 if(!p||!Array.isArray(p.icons)||!Array.isArray(p.subs))throw Error("Personalization could not be read");
 return p;
}
function personalView(){try{return readPersonalization();}catch{return {icons:[],subs:[]};}}
function validIcon(value){return typeof value==="string"&&value.length<=110000&&/^data:image\/jpeg;base64,[A-Za-z0-9+/]+={0,2}$/.test(value);}
function merchantIcon(merchant){return personalView().icons.find(x=>Array.isArray(x)&&x[0]===merchantKey(merchant)&&validIcon(x[1]))?.[1]||"";}
function setMerchantIcon(merchant,icon){
 const key=merchantKey(merchant);if(!key||key.length>200)throw Error("Enter a valid merchant");
 if(icon!==null&&!validIcon(icon))throw Error("Invalid icon");
 const p=readPersonalization();p.icons=p.icons.filter(x=>x[0]!==key);
 if(icon!==null){if(p.icons.length>=100)throw Error("Icon limit reached");p.icons.push([key,icon]);}
 localStorage.setItem("moneylens.personalization.v1",JSON.stringify(p));
}
function customSubcategories(category){return personalView().subs.filter(x=>Array.isArray(x)&&x[0]===category&&typeof x[1]==="string").map(x=>x[1]);}
function addCustomSubcategory(category,name){
 const clean=String(name??"").trim().replace(/\s+/g," ");
 if(!clean||clean.length>60||!allCategories().some(c=>c.id===category))throw Error("Enter a valid subcategory");
 const existing=(categoryMeta(category).subs||[]).find(s=>s.toLowerCase()===clean.toLowerCase());if(existing)return existing;
 const p=readPersonalization();if(p.subs.length>=200)throw Error("Subcategory limit reached");
 p.subs.push([category,clean]);localStorage.setItem("moneylens.personalization.v1",JSON.stringify(p));return clean;
}
function merchantIconMarkup(merchant,emoji){
 const image=merchantIcon(merchant);return image?'<img class="merchant-icon-image" alt="" src="'+esc(image)+'">':esc(emoji);
}
function allCategories() {
  return [...BUILTIN_CATEGORIES, ...loadCustomCategories()].map(c=>({...c,subs:[...(c.subs||[]),...customSubcategories(c.id)]}));
}

function categoryMeta(catId) {
  const cat = allCategories().find(c => c.id === catId);
  // Backward compat alias: also return .icon for old code that expects it
  if (cat) return { ...cat, icon: cat.emoji };
  return { id: catId ?? "Other", name: catId ?? "Other", emoji: "📦", icon: "📦", color: "#94A3B8" };
}

function colorForMerchant(name) {
  const l = String(name??"").toLowerCase();
  if (l.includes("cred"))    return RED;
  if (l.includes("amazon"))  return PURP;
  if (l.includes("blinkit")) return TEAL;
  if (l.includes("swiggy"))  return ORG;
  return TEAL;
}

// Load the bundled QR decoder only when needed.
function loadScript(src) {
  return new Promise((resolve, reject) => {
    const s = Object.assign(document.createElement("script"), {
      src,
      onload: resolve,
      onerror: reject
    });
    document.head.appendChild(s);
  });
}

var browserSyncRecords;
var browserStorageBlocked;
var browserStorageSnapshot;
var pendingZepto=[],pendingAmazon=[];
const syncCategoryPairs=[["Groceries","groceries"],["Food","foodDelivery"],["Shopping","shopping"],["Beauty","beauty"],["Supplements","supplements"],["Clothing","clothing"],["Bills","bills"],["Transport","transport"],["Subscriptions","subscriptions"],["Electronics","electronics"],["Travel","travel"],["Entertainment","entertainment"],["Medical","medical"],["Education","education"],["Fitness","fitness"],["Housing","housing"],["Household","household"],["Domestic Help","domesticHelp"],["Vehicle","vehicle"],["Insurance","insurance"],["Taxes","taxes"],["Finance","finance"],["Family","family"],["Pets","pets"],["Festivals","festivals"],["Gifts","gifts"],["Charity","charity"],["Work","work"],["Jewellery","jewellery"],["Digital Services","digitalServices"],["Agriculture","agriculture"],["Services","miscServices"],["Other","other"]];
const syncUUID=x=>typeof x==="string"&&/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(x);
const syncID=x=>String(x).toLowerCase();
function wireCategory(id){const c=syncCategoryPairs.find(p=>p[0]===id);if(!c)throw Error("Custom parent category '"+id+"' is not portable. Assign a built-in parent and custom subcategory before syncing.");return c[1];}
function browserCategory(id){const c=syncCategoryPairs.find(p=>p[1]===id);if(!c)throw Error("Unsupported native category "+id);return c[0];}
function wireDate(iso){const d=new Date(iso);if(!Number.isFinite(d.getTime()))throw Error("Invalid purchase date");const p=new Intl.DateTimeFormat("en-GB",{timeZone:"Asia/Kolkata",year:"numeric",month:"2-digit",day:"2-digit"}).formatToParts(d);const v=t=>p.find(x=>x.type===t).value;return v("year")+"-"+v("month")+"-"+v("day");}
const validMoney=n=>typeof n==="number"&&Number.isFinite(n)&&n>=0&&n<=Number.MAX_SAFE_INTEGER/100;
function wireTime(iso){
 return new Intl.DateTimeFormat("en-GB",{timeZone:"Asia/Kolkata",hour:"2-digit",minute:"2-digit",hourCycle:"h23"}).format(new Date(iso));
}
function toWire(tx,old){
 if(!syncUUID(tx.id)||!/^\d{4}-\d{2}-\d{2}$/.test(tx.date||"")||purchaseDate(tx.date)!==tx.date||!validMoney(tx.amount)||!String(tx.merchant||"").trim())throw Error("Correct invalid merchant/date/amount or legacy ID before sync: "+String(tx.merchant||"Unknown"));
 const sources=["receiptEmail","shareSheet","screenshotOCR","bankFeed","paymentNotification","upiDeepLink","manual"];
 const source=sources.includes(tx.source)?tx.source:tx.source==="receipt"?"shareSheet":tx.source==="upi"?"upiDeepLink":"manual";
 const items=(tx.items||[]).map((item,i)=>{
   const q=Number(item.quantity??1);
   if(!Number.isInteger(q)||q<1||q>10000||!validMoney(Number(item.price))||!String(item.name||"").trim())throw Error("Unsupported item quantity/price: "+item.name+". Native sync requires integer pack count.");
   const prior=syncUUID(item.id)?old?.items?.find(x=>syncID(x.id)===syncID(item.id)):old?.items?.[i];
   const price=prior&&prior.name===item.name&&prior.quantity===q&&Math.abs(prior.unitPrice*q-Number(item.price))<0.0000001?prior.unitPrice:Number(item.price)/q;
   return {id:syncUUID(item.id)?syncID(item.id):prior?.id??uid(),name:item.name,quantity:q,unitPrice:price,category:wireCategory(item.category||tx.category),categoryConfidence:["high","medium","low"].includes(item.confidence)?item.confidence:"medium",...(prior?.sku?{sku:prior.sku}:{}),...(item.subcategory?{subcategory:item.subcategory}:{}),...(item.productAlias?{productAlias:item.productAlias}:{})};
 });
 const receipt=tx.receipt?{adapter:String(tx.receipt.adapter||"Generic"),warnings:Array.isArray(tx.receipt.warnings)?tx.receipt.warnings.map(String):[],...Object.fromEntries(["invoiceNumber","subtotal","fees","discount","tax"].filter(k=>tx.receipt[k]!==null&&tx.receipt[k]!==undefined).map(k=>[k,tx.receipt[k]]))}:undefined;
 return {id:syncID(tx.id),...(tx.creditKind ? {creditKind:tx.creditKind} : {}),...(tx.liteTopUp ? {liteTopUp:true} : {}),...(tx.liteFundingID ? {liteFundingID:syncID(tx.liteFundingID)} : {}),...(typeof tx.upiPending === "boolean" ? {upiPending:tx.upiPending} : {}),date:old&&wireDate(old.date)===tx.date&&(!tx.time||tx.time===wireTime(old.date))?old.date:new Date(tx.date+"T"+(tx.time||"12:00")+":00+05:30").toISOString().replace(".000Z","Z"),merchant:tx.merchant,sourceApp:tx.sourceApp||old?.sourceApp||tx.merchant,amount:tx.amount,currencyCode:"INR",category:wireCategory(tx.category),source,items,confidence:typeof old?.confidence==="number"?old.confidence:0.9,...(tx.paymentApp||old?.paymentApp?{paymentApp:tx.paymentApp||old.paymentApp}:{}),...(receipt?{receipt}:{}),...(tx.subcategory?{subcategory:tx.subcategory}:{})};
}
function fromWire(tx){
 if(!syncUUID(tx.id)||!validMoney(tx.amount)||tx.currencyCode!=="INR"||typeof tx.merchant!=="string"||!tx.merchant.trim()||!Array.isArray(tx.items)||!Number.isFinite(tx.confidence)||typeof tx.sourceApp!=="string"||!["receiptEmail","shareSheet","screenshotOCR","bankFeed","paymentNotification","upiDeepLink","manual"].includes(tx.source))throw Error("Unsupported transaction in sync file");
 const ids=new Set();
 const items=tx.items.map(i=>{
   if(!syncUUID(i.id)||ids.has(syncID(i.id))||typeof i.name!=="string"||!Number.isInteger(i.quantity)||i.quantity<=0||!validMoney(i.unitPrice)||!["high","medium","low"].includes(i.categoryConfidence)||!validMoney(i.unitPrice*i.quantity))throw Error("Invalid sync item");
   ids.add(syncID(i.id));return {id:syncID(i.id),name:i.name,quantity:i.quantity,price:i.unitPrice*i.quantity,category:browserCategory(i.category),confidence:i.categoryConfidence,subcategory:i.subcategory,productAlias:i.productAlias};
 });
 if(tx.receipt&&(!Array.isArray(tx.receipt.warnings)||tx.receipt.warnings.some(x=>typeof x!=="string")||typeof tx.receipt.adapter!=="string"))throw Error("Invalid receipt evidence");
 return {id:syncID(tx.id),...(tx.creditKind ? {creditKind:tx.creditKind} : {}),...(tx.liteTopUp ? {liteTopUp:true} : {}),...(tx.liteFundingID ? {liteFundingID:syncID(tx.liteFundingID)} : {}),...(typeof tx.upiPending === "boolean" ? {upiPending:tx.upiPending} : {}),date:wireDate(tx.date),time:wireTime(tx.date),merchant:tx.merchant,sourceApp:tx.sourceApp,paymentApp:tx.paymentApp,...(/^UPI Lite summary · [1-9]\d*$/.test(tx.paymentApp)?{liteSummaryCount:Number(tx.paymentApp.split(" ").pop())}:{}),amount:tx.amount,category:browserCategory(tx.category),subcategory:tx.subcategory,source:tx.source,items,receipt:tx.receipt};
}
function stableJSON(value){
 if(Array.isArray(value))return "["+value.map(stableJSON).join(",")+"]";
 if(value&&typeof value==="object")return "{"+Object.keys(value).filter(k=>value[k]!==undefined).sort().map(k=>JSON.stringify(k)+":"+stableJSON(value[k])).join(",")+"}";
 return JSON.stringify(value);
}
function validateSyncLedger(input){
 if(!input||input.format!=="moneylens-sync-1"||!Array.isArray(input.records)||input.records.length>100000)throw Error("Invalid sync format");
 const ids=new Set(),records=[];
 for(const raw of input.records){
  if(!raw||!syncUUID(raw.id)||ids.has(syncID(raw.id))||!syncUUID(raw.revision)||raw.revision!==syncID(raw.revision)||!Array.isArray(raw.ancestors)||raw.ancestors.length>2000||new Set(raw.ancestors).size!==raw.ancestors.length||raw.ancestors.includes(raw.revision)||raw.ancestors.some(x=>!syncUUID(x)||x!==syncID(x)))throw Error("Invalid sync revision");
  const id=syncID(raw.id);ids.add(id);
  if(raw.transactionJSON!==undefined&&raw.transactionJSON!==null&&typeof raw.transactionJSON!=="string")throw Error("Invalid transaction payload");
  const payload=raw.transactionJSON!=null?JSON.parse(raw.transactionJSON):raw.transaction??null;
  if(payload!=null){if(syncID(payload.id)!==id)throw Error("Record ID mismatch");fromWire(payload);}
  records.push({id,revision:raw.revision,ancestors:raw.ancestors,transaction:payload,transactionJSON:payload==null?null:raw.transactionJSON??JSON.stringify(payload)});
 }
 return {format:"moneylens-sync-1",records};
}
function sameWire(a,b){
 if(a==null||b==null)return a==null&&b==null;
 // Swift UUID encoder uses uppercase; web uses lowercase.
 const normalize=x=>({...x,id:syncID(x.id),items:x.items.map(i=>({...i,id:syncID(i.id)}))});
 return stableJSON(normalize(a))===stableJSON(normalize(b));
}
function mergeSyncLedgers(local,incoming,policy="reject"){
 local=validateSyncLedger(local);incoming=validateSyncLedger(incoming);
 const map=new Map(local.records.map(x=>[x.id,x])),conflicts=[];
 for(const remote of incoming.records){
  const current=map.get(remote.id);if(!current){map.set(remote.id,remote);continue;}
  if(current.revision===remote.revision){if(!sameWire(current.transaction,remote.transaction)||stableJSON([...current.ancestors].sort())!==stableJSON([...remote.ancestors].sort()))throw Error("Mismatched identical revision");continue;}
  const rn=remote.ancestors.includes(current.revision),ln=current.ancestors.includes(remote.revision);
  if(rn&&ln)throw Error("Invalid revision cycle");
  if(rn){if(current.ancestors.some(x=>!remote.ancestors.includes(x)))throw Error("Invalid ancestry");map.set(remote.id,remote);}
  else if(ln){if(remote.ancestors.some(x=>!current.ancestors.includes(x)))throw Error("Invalid ancestry");}
  else {
   conflicts.push({id:remote.id,local:current.transaction,incoming:remote.transaction});
   if(policy!=="reject"){const chosen=policy==="local"?current:remote;map.set(remote.id,{id:remote.id,revision:uid(),ancestors:[...new Set([...current.ancestors,...remote.ancestors,current.revision,remote.revision])].sort(),transaction:chosen.transaction,transactionJSON:chosen.transactionJSON});}
  }
 }
 return {ledger:validateSyncLedger({format:"moneylens-sync-1",records:[...map.values()]}),conflicts};
}
function revisionFor(old,id){return {id,revision:uid(),ancestors:old?[...new Set([...old.ancestors,old.revision])].sort():[],wire:old?.wire??null,wireJSON:old?.wireJSON??null,dirty:true};}
function writeBrowserSnapshot(value){
 const current=localStorage.getItem("moneylens.transactions");
 if(current!==browserStorageSnapshot)throw Error("Another tab changed expenses. Reload this tab before saving or syncing.");
 if(value.pendingAmazon===undefined && pendingAmazon.length)value.pendingAmazon=pendingAmazon;
 if(value.pendingZepto===undefined && pendingZepto.length)value.pendingZepto=pendingZepto;
 const encoded=JSON.stringify(value);
 localStorage.setItem("moneylens.transactions",encoded);
 browserStorageSnapshot=encoded;
}
function persistBrowserTransactions(next,pending=pendingZepto,amazon=pendingAmazon){
 if(browserStorageBlocked)throw Error("Existing storage is unreadable");
 validateLiteBalances(next);
 const previous=new Map(state.transactions.map(t=>[syncID(t.id),t])),old=new Map((browserSyncRecords||[]).map(r=>[r.id,r])),newRows=new Map(next.map(t=>[syncID(t.id),t]));
 if(newRows.size!==next.length)throw Error("Duplicate transaction IDs");
 const records=[];
 // Seed existing legacy rows before the first mutation so a deletion receives a tombstone.
 for(const [id] of previous)if(!old.has(id))old.set(id,revisionFor(null,id));
 for(const [id,tx] of newRows){const prior=old.get(id);records.push(prior&&stableJSON(previous.get(id))===stableJSON(tx)?prior:revisionFor(prior,id));}
 for(const [id,prior] of old)if(!newRows.has(id))records.push(previous.has(id)?{...revisionFor(prior,id),wire:null,wireJSON:null,dirty:false}:prior);
 if(records.some(r=>r.ancestors.length>2000))throw Error("Revision history limit");
 writeBrowserSnapshot({format:"moneylens-local-1",transactions:next,records,pendingZepto:pending,pendingAmazon:amazon});
 pendingAmazon=amazon;
 pendingZepto=pending;
 browserSyncRecords=records;state.transactions=next;
}
function prepareBrowserLedger(){
 if(browserStorageBlocked)throw Error("Existing storage is unreadable");
 const map=new Map((browserSyncRecords||[]).map(r=>[r.id,r])),rows=new Map(state.transactions.map(t=>[syncID(t.id),t]));
 for(const [id,tx] of rows){if(!map.has(id))map.set(id,revisionFor(null,id));const r=map.get(id);if(r.dirty||!r.wire){const wire=toWire(tx,r.wire);map.set(id,{...r,wire,wireJSON:JSON.stringify(wire),dirty:false});}}
 const records=[...map.values()];
 const ledger=validateSyncLedger({format:"moneylens-sync-1",records:records.map(r=>({id:r.id,revision:r.revision,ancestors:r.ancestors,transaction:rows.has(r.id)?r.wire:null,transactionJSON:rows.has(r.id)?r.wireJSON??JSON.stringify(r.wire):null}))});
 writeBrowserSnapshot({format:"moneylens-local-1",transactions:state.transactions,records});
 browserSyncRecords=records;return ledger;
}
function applyBrowserLedger(ledger){
 const current=new Map(state.transactions.map(t=>[syncID(t.id),t])),stamps=new Map((browserSyncRecords||[]).map(r=>[r.id,r]));
 const rows=[],records=[];
 for(const r of ledger.records){if(r.transaction){const existing=current.get(r.id);rows.push(existing&&sameWire(stamps.get(r.id)?.wire,r.transaction)?existing:fromWire(r.transaction));}records.push({id:r.id,revision:r.revision,ancestors:r.ancestors,wire:r.transaction,wireJSON:r.transactionJSON,dirty:false});}
 validateLiteBalances(rows);
 writeBrowserSnapshot({format:"moneylens-local-1",transactions:rows,records});
 browserSyncRecords=records;state.transactions=rows;
}

function validateLiteBalances(rows) {
  const topUps = new Map(rows.filter(tx => tx.liteTopUp).map(tx => [syncID(tx.id), {tx, remaining:Math.round(tx.amount * 100)}]));
  for (const {tx} of topUps.values()) {
    if (!validMoney(tx.amount) || tx.amount <= 0 || tx.creditKind || tx.liteFundingID || tx.upiPending) {
      throw Error("A UPI Lite top-up must be a positive debit in rupees.");
    }
  }
  for (const tx of rows) {
    if (!tx.liteFundingID) continue;
    const funding = topUps.get(syncID(tx.liteFundingID));
    const cents = Math.round(tx.amount * 100);
    if (!funding || tx.date < funding.tx.date || cents <= 0 || tx.creditKind || tx.liteTopUp || cents > funding.remaining) {
      throw Error("This change would leave a UPI Lite purchase without a valid top-up or enough balance.");
    }
    funding.remaining -= cents;
  }
}
async function syncKey(passphrase,salt){
 const key=await crypto.subtle.importKey("raw",new TextEncoder().encode(passphrase),"PBKDF2",false,["deriveKey"]);
 return crypto.subtle.deriveKey({name:"PBKDF2",salt,iterations:600000,hash:"SHA-256"},key,{name:"AES-GCM",length:256},false,["encrypt","decrypt"]);
}
async function sealSync(ledger,passphrase){
 if([...passphrase].length<12||!passphrase.trim())throw Error("Use at least 12 characters");
 const portable={format:ledger.format,records:ledger.records.map(r=>({id:r.id,revision:r.revision,ancestors:r.ancestors,transactionJSON:r.transactionJSON??(r.transaction?JSON.stringify(r.transaction):null)}))};
 const plain=new TextEncoder().encode(JSON.stringify(portable));if(plain.length>50*1024*1024-49)throw Error("Sync file exceeds 50 MB");
 const header=new Uint8Array(21);header.set(new TextEncoder().encode("MLBK2"));header.set(crypto.getRandomValues(new Uint8Array(16)),5);
 const iv=crypto.getRandomValues(new Uint8Array(12)),key=await syncKey(passphrase,header.slice(5));
 const encrypted=new Uint8Array(await crypto.subtle.encrypt({name:"AES-GCM",iv,additionalData:header,tagLength:128},key,plain));
 const file=new Uint8Array(33+encrypted.length);file.set(header);file.set(iv,21);file.set(encrypted,33);return file;
}
async function openSync(bytes,passphrase){
 if(bytes.length<49||bytes.length>50*1024*1024||new TextDecoder().decode(bytes.slice(0,5))!=="MLBK2")throw Error("Unsupported sync file");
 const header=bytes.slice(0,21),key=await syncKey(passphrase,header.slice(5));let plaintext;
 try{plaintext=await crypto.subtle.decrypt({name:"AES-GCM",iv:bytes.slice(21,33),additionalData:header,tagLength:128},key,bytes.slice(33));}catch{throw Error("Wrong passphrase or damaged sync file");}
 const payload=JSON.parse(new TextDecoder().decode(plaintext));
 if(!Array.isArray(payload?.records)||payload.records.some(r=>!Object.prototype.hasOwnProperty.call(r,"transactionJSON")))throw Error("Unsupported sync record encoding");
 return validateSyncLedger(payload);
}
// Full web backups preserve local-only transaction fields, settings and revision history.
const backupKeys = ["transactions","import-draft.v1","household.v1","custom_cats","learned_categories",
  "personalization.v1","web-bills.v1","web-holdings.v1","market-watchlist.v1","school.v1","web-privacy-cover.v1"];
function backupSnapshot() {
  return Object.fromEntries(backupKeys.map(k=>[k,localStorage.getItem("moneylens."+k)]));
}
function validateBackup(data) {
  const invalid = () => {throw Error("This backup is incomplete or contains invalid data.");};
  if (!data || !backupKeys.every(k=>Object.hasOwn(data,k) && (data[k]===null||typeof data[k]==="string"))) invalid();
  const read = key => JSON.parse(data[key]);
  const ledger=read("transactions"), rows=Array.isArray(ledger)?ledger:ledger?.transactions ?? [];
  if (data.transactions!==null && !Array.isArray(ledger) && (ledger?.format!=="moneylens-local-1" ||
      !Array.isArray(ledger.transactions)||!Array.isArray(ledger.records)||ledger.records.some(r=>!syncUUID(r?.id)||!Array.isArray(r.ancestors)))) invalid();
  const text=v=>typeof v==="string";
  if(data["web-privacy-cover.v1"]!==null && !["on","off"].includes(data["web-privacy-cover.v1"]))invalid();
  if(ledger?.pendingAmazon!==undefined&&(!Array.isArray(ledger.pendingAmazon)||!ledger.pendingAmazon.every(MoneyLensAmazon.valid)))invalid();
  if(ledger?.pendingZepto && (!Array.isArray(ledger.pendingZepto)||!ledger.pendingZepto.every(MoneyLensZepto.validPart)))invalid();
  const validItem=i=>text(i?.name)&&validMoney(i.price)&&(!i.quantity||Number.isFinite(i.quantity));
  if(new Set(rows.map(t=>syncID(t?.id))).size!==rows.length || rows.some(t=>!syncUUID(t?.id)||!text(t.merchant)||
     (t.liteSummaryCount!=null&&(!Number.isSafeInteger(t.liteSummaryCount)||t.liteSummaryCount<1||t.liteTopUp||t.liteFundingID||t.creditKind))||
     (t.bankFingerprint!=null&&!/^[a-f0-9]{64}$/.test(t.bankFingerprint))||!text(t.date)||(t.time!=null&&!/^(?:[01]\d|2[0-3]):[0-5]\d$/.test(t.time))||!validMoney(t.amount)||!Array.isArray(t.items??[])||t.items?.some(i=>!validItem(i))||
     (t.receipt&&!Array.isArray(t.receipt.warnings??[]))||(t.upiRequest&&(!t.upiPending||!text(t.upiRequest)||!parsePaymentQR(t.upiRequest))))) invalid();
  validateLiteBalances(rows);
  for(const t of rows)if(t.split){
    const s=t.split;
    if(!canRelabel(t)||!Array.isArray(s.people)||s.people.some(p=>!text(p?.name))||
      !Array.isArray(s.lines)||s.lines.length!==(t.items||[]).length||s.lines.some(l=>!l||!Number.isInteger(l.owner)))invalid();
    splitShares(t,s);
  }
  const plan=read("household.v1");
  if(plan && (!Array.isArray(plan.people)||plan.people.length!==2||
      plan.people.some(p=>!text(p?.name)||!validMoney(p.income)||!["sleep","work","care","study"].every(k=>validMoney(p[k])))||
      !Array.isArray(plan.costs)||plan.costs.some(c=>!text(c?.name)||!validMoney(c.amount))||
      !Array.isArray(plan.duties)||plan.duties.some(d=>!text(d?.name)||!text(d.owner))||!validMoney(plan.percent)||plan.percent>100)) invalid();
  const draft=read("import-draft.v1");
  if(draft && (!text(draft.receiptText)||(draft.transaction!==null&&(!syncUUID(draft.transaction?.id)||
     !Array.isArray(draft.transaction.items)||draft.transaction.items.some(i=>!text(i?.name)))))) invalid();
  for(const k of ["custom_cats","learned_categories","web-bills.v1","web-holdings.v1","market-watchlist.v1"]) {
    if(data[k]!==null&&!Array.isArray(read(k))) invalid();
  }
  if(read("custom_cats")?.some(c=>!text(c?.name)||!text(c.id)||!text(c.emoji)||!/^#[0-9a-f]{6}$/i.test(c.color))) invalid();
  if(read("learned_categories")?.some(pair=>!Array.isArray(pair)||!pair.every(text))) invalid();
  if(read("web-bills.v1")?.some(b=>!text(b?.id)||!text(b.name)||!text(b.due)||!validMoney(b.amount))) invalid();
  if(read("web-holdings.v1")?.some(h=>!text(h?.id)||!text(h.name)||![h.units,h.cost,h.price].every(Number.isFinite))) invalid();
  const personal=read("personalization.v1");
  if(personal?.merchants && (!Array.isArray(personal.merchants)||personal.merchants.some(r=>!text(r?.name)||!text(r.key)||!text(r.category)||r.subcategory!=null&&!text(r.subcategory)))) invalid();
  if(personal && ![personal.icons,personal.subs].every(list=>Array.isArray(list)&&list.every(pair=>Array.isArray(pair)&&pair.every(text)))) invalid();
  read("school.v1");
  return rows.length;
}

const backupMagic = new TextEncoder().encode("MoneyLens-Web-1\n");
async function sealBackup(data,password) {
  if(password.trim().length<12) throw Error("Use at least 12 characters and keep the passphrase somewhere safe.");
  validateBackup(data);
  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));
  const key=await syncKey(password,salt);
  const payload=new TextEncoder().encode(JSON.stringify({created:new Date().toISOString(),data}));
  const encrypted=await crypto.subtle.encrypt({name:"AES-GCM",iv,additionalData:backupMagic},key,payload);
  return new Blob([backupMagic,salt,iv,encrypted],{type:"application/octet-stream"});
}
async function openBackup(bytes,password) {
  const offset=backupMagic.length;
  if(bytes.length<offset+44 || !backupMagic.every((v,i)=>bytes[i]===v)) throw Error("Choose a full MoneyLens .mlbackup file.");
  const key=await syncKey(password,bytes.slice(offset,offset+16));
  let decrypted;
  try {decrypted=await crypto.subtle.decrypt({name:"AES-GCM",iv:bytes.slice(offset+16,offset+28),additionalData:backupMagic},key,bytes.slice(offset+28));}
  catch {throw Error("Incorrect passphrase or damaged backup. Nothing changed.");}
  const {created,data}=JSON.parse(new TextDecoder().decode(decrypted));
  return {data,created,count:validateBackup(data)};
}
function restoreBackup(data,original) {
  validateBackup(data);
  if(JSON.stringify(backupSnapshot())!==JSON.stringify(original)) throw Error("Local data changed. Preview again.");
  const set=(key,value)=>value===null?localStorage.removeItem("moneylens."+key):localStorage.setItem("moneylens."+key,value);
  // Write shrinking entries first so the previous values also fit if a write fails.
  const delta=k=>(data[k]?.length||0)-(original[k]?.length||0);
  const written=[];
  try {
    for(const k of backupKeys.filter(k=>data[k]!==original[k]).sort((a,b)=>delta(a)-delta(b))){
      set(k,data[k]);written.push(k);
    }
  } catch(error) {
    for(const k of written.reverse()) set(k,original[k]);
    throw Error("Could not restore. Check free storage and try again.");
  }
}
function transactionsCSV(rows) {
  const spending=new Map(spendingFor(rows).map(t=>[t.id,t.amount]));
  const cell=value=>{
    let s=String(value??"");
    if(typeof value==="string" && /^\s*[=+@-]/.test(s)) s="'"+s;
    return '"'+s.replaceAll('"','""')+'"';
  };
  const header=["Date","Merchant","Type","Amount INR","Bank debit INR","Credit INR","Spending INR","Category","Subcategory","Items","ID","Lite funding ID","Local time"];
  return "\uFEFF"+[header,...rows.map(t=>{
    const kind=t.cardRepayment?"Card repayment":t.creditKind||(t.upiPending?"Pending":t.liteTopUp?"Lite top-up":t.liteSummaryCount?"Lite daily total":t.liteFundingID?"Lite purchase":"Expense");
    return [t.date,t.merchant,kind,t.amount,!t.upiPending&&!t.creditKind&&!t.liteFundingID&&!t.liteSummaryCount?t.amount:0,t.creditKind?t.amount:0,
      spending.get(t.id)||0,t.category,t.subcategory,
      (t.items||[]).map(i=>i.name+" × "+(i.quantity??1)+" ("+i.price+")").join(" | "),t.id,t.liteFundingID,t.time];
  })].map(row=>row.map(cell).join(",")).join("\r\n");
}
function generateBackupPassphrase() {
  // Each of the 32 symbols has exactly eight possible byte values.
  const alphabet="ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const bytes=crypto.getRandomValues(new Uint8Array(32));
  return Array.from(bytes,b=>alphabet[b & 31]).join("").match(/.{4}/g).join("-");
}

function showBackup(root) {
  root.innerHTML=`<section class="card backup-panel"><h2>Save everything</h2>
    <p>${state.transactions.length} transactions on this device. Includes items, UPI Lite, your draft, household plan, categories, bills, portfolio, watchlist, lesson progress and preferences.</p>
    <label>Backup passphrase<input data-password type="password" autocomplete="new-password" autocapitalize="none" autocorrect="off" spellcheck="false" placeholder="Generate one or enter 12+ characters"></label>
    <div class="key-actions"><button class="secondary" data-generate>Generate strong passphrase</button><button class="secondary" data-reveal>Show</button><button class="secondary" data-copy>Copy</button></div>
    <p data-key-status role="status">Keep the passphrase in your password manager. MoneyLens cannot recover it for you.</p>
    <label class="key-confirm" hidden><input type="checkbox" data-kept>I saved this passphrase separately</label>
    <button class="primary" data-backup>Create encrypted backup</button><div data-files></div>
    <p data-message role="status"></p></section>
    <section class="card backup-panel"><h2>Restore a backup</h2>
    <p>Use the original passphrase for this file. Preview it before replacing your data.</p>
    <label>Original passphrase<input data-unlock type="password" autocomplete="off" autocorrect="off" autocapitalize="none" spellcheck="false"></label>
    <label>Full backup file<input type="file" data-file accept=".mlbackup,application/octet-stream"></label>
    <button class="secondary" data-preview>Preview backup</button>
    <p role="status" data-review></p><button class="primary" data-restore hidden>Replace local data</button></section>
    <section class="card backup-panel"><h2>Transaction spreadsheet</h2>
    <p>Unencrypted CSV for Numbers or Excel. Use the encrypted backup for recovery.</p>
    <button class="secondary" data-csv>Export CSV</button><div data-sheet></div></section>
    <section class="card backup-panel"><h2>Encrypted transaction sync</h2>
    <p>Merge supported transactions with another MoneyLens device using an .enc file.</p>
    <button class="secondary" data-sync>Open encrypted sync</button></section>`;
  const q=name=>root.querySelector("[data-"+name+"]");
  const password=q("password"),unlock=q("unlock"),kept=q("kept"),note=q("key-status");
  function resetExport(generated){
    const link=q("files").querySelector("a");
    if(link)URL.revokeObjectURL(link.href);
    q("files").replaceChildren();
    q("message").textContent="";
    kept.checked=false;
    kept.parentElement.hidden=!generated;
    q("backup").disabled=generated;
    note.textContent=generated?"Save this passphrase in your password manager before leaving. MoneyLens does not store it.":"Keep the passphrase separately. You need it to restore the backup.";
  }
  q("generate").onclick=()=>{
    if(password.value && !confirm("Replace the current passphrase? Older backups still need their original passphrase."))return;
    password.value=generateBackupPassphrase();
    password.type="password";
    q("reveal").textContent="Show";
    resetExport(true);
  };
  q("reveal").onclick=()=>{
    password.type=password.type==="password"?"text":"password";
    q("reveal").textContent=password.type==="text"?"Hide":"Show";
  };
  q("copy").onclick=async()=>{
    if(!password.value){note.textContent="Generate or enter a passphrase first.";return;}
    try{
      await navigator.clipboard.writeText(password.value);
      note.textContent="Copied. Save it separately, then clear your clipboard.";
    }catch{
      password.type="text";q("reveal").textContent="Hide";
      password.focus();password.select();
      note.textContent="Use Copy on the selected passphrase and save it separately.";
    }
  };
  kept.onchange=()=>{q("backup").disabled=!kept.checked;};
  password.oninput=()=>resetExport(!kept.parentElement.hidden);
  let preview, original;
  const clear=()=>{preview=null;q("restore").hidden=true;q("review").textContent="";};
  unlock.oninput=clear;q("file").onchange=clear;
  q("sync").onclick=showSyncDialog;
  function offer(blob,ext,slot) {
    const file=new File([blob],"MoneyLens-"+localDate()+"."+ext,{type:blob.type});
    const link=document.createElement("a");
    link.href=URL.createObjectURL(file);link.download=file.name;link.textContent="Download "+file.name;
    const previous=slot.querySelector("a");
    if(previous) URL.revokeObjectURL(previous.href);
    slot.replaceChildren(link);
    if(navigator.canShare?.({files:[file]})){
      const share=document.createElement("button");
      share.className="primary"; share.textContent="Share or Save to Files";
      share.onclick=async()=>{try{await navigator.share({files:[file]});}catch(e){if(e.name!=="AbortError")alert("Use the download link to save this file.");}};
      slot.prepend(share);
    } else link.click();
  }
  q("backup").onclick=async()=>{
    if(!kept.parentElement.hidden&&!kept.checked)return;
    const controls=[password,kept,q("generate"),q("backup")];
    controls.forEach(el=>el.disabled=true);
    q("message").textContent="Encrypting…";
    try {
      offer(await sealBackup(backupSnapshot(),password.value),"mlbackup",q("files"));
      password.value="";
      password.type="password";
      q("reveal").textContent="Show";
      kept.checked=false;
      kept.parentElement.hidden=true;
      note.textContent="Passphrase cleared. Keep your saved copy for restore.";
      q("message").textContent="Backup ready. Save this file in Files or a private folder.";
    }catch(e){q("message").textContent=e.message;}
    finally{controls.forEach(el=>el.disabled=false);}
  };
  q("csv").onclick=()=>offer(new Blob([transactionsCSV(state.transactions)],{type:"text/csv"}),"csv",q("sheet"));
  q("preview").onclick=async()=>{
    clear();
    const file=q("file").files[0],pass=unlock.value;
    if(!file||file.size>50*1024*1024){q("review").textContent="Choose a backup under 50 MB.";return;}
    q("review").textContent="Checking file…";
    try {
      const candidate=await openBackup(new Uint8Array(await file.arrayBuffer()),pass);
      if(file!==q("file").files[0]||pass!==unlock.value)return;
      unlock.value="";
      preview=candidate;original=backupSnapshot();
      q("review").textContent=`${new Date(preview.created).toLocaleString("en-IN")} · ${preview.count} transactions. This replaces ${state.transactions.length} local transactions and all listed settings. Save your current data first.`;
      q("restore").hidden=false;
    }catch(e){q("review").textContent=e.message;}
  };
  q("restore").onclick=()=>{
    if(!preview||!confirm("Replace all local MoneyLens data with this backup? This cannot be undone."))return;
    try{restoreBackup(preview.data,original);location.reload();}
    catch(e){clear();q("review").textContent=e.message;}
  };
}

function showSyncDialog(){
 if(document.getElementById("syncDialog"))return;
 const dialog=document.createElement("dialog");dialog.id="syncDialog";dialog.className="personalization-dialog";
 dialog.innerHTML='<h2>Encrypted file sync</h2><p>Exchange expenses and deletion history with your iPhone or another browser. This is manual file sync, not live cloud sync.</p><label>Shared passphrase<input id="syncPassword" type="password" autocomplete="off"></label><button class="primary" id="syncExport">Export sync file</button><label>Import .enc file<input type="file" id="syncFile" accept=".enc"></label><button class="secondary" id="syncPreview">Preview import</button><div id="syncReview"></div><p id="syncStatus" role="status"></p><button class="secondary" id="syncClose">Close</button>';
 document.body.appendChild(dialog);const q=id=>dialog.querySelector("#"+id),status=m=>q("syncStatus").textContent=m;let incoming=null,signature="";
 const busy=async fn=>{q("syncExport").disabled=q("syncPreview").disabled=true;try{await fn();}catch(e){status(e.message);}finally{q("syncExport").disabled=q("syncPreview").disabled=false;}};
 q("syncExport").onclick=()=>busy(async()=>{status("Encrypting…");const bytes=await sealSync(prepareBrowserLedger(),q("syncPassword").value);const url=URL.createObjectURL(new Blob([bytes],{type:"application/octet-stream"}));const a=document.createElement("a");a.href=url;a.download="moneylens_sync_"+uid()+".enc";a.click();setTimeout(()=>URL.revokeObjectURL(url),60000);status("Encrypted file generated.");});
 const describe=t=>t?String(t.merchant)+" · "+fmt(t.amount)+" · "+wireDate(t.date):"Deleted";
 const preview=()=>{const result=mergeSyncLedgers(prepareBrowserLedger(),incoming);signature=stableJSON(result.conflicts);q("syncReview").innerHTML='<p>'+incoming.records.filter(r=>r.transaction).length+' active expenses · '+incoming.records.filter(r=>!r.transaction).length+' deletion markers · '+result.conflicts.length+' conflicts</p>'+result.conflicts.map(c=>'<p>'+esc(c.id.slice(0,8)+": This device: "+describe(c.local)+" | File: "+describe(c.incoming))+'</p>').join("")+(result.conflicts.length?'<button class="secondary" data-policy="local">Keep this device for conflicts</button><button class="secondary" data-policy="incoming">Use file for conflicts</button>':'<button class="primary" data-policy="reject">Merge sync file</button>');};
 q("syncPreview").onclick=()=>busy(async()=>{incoming=null;q("syncReview").replaceChildren();const file=q("syncFile").files[0];if(!file||file.size>50*1024*1024)throw Error("Choose a sync file under 50 MB");status("Decrypting…");incoming=await openSync(new Uint8Array(await file.arrayBuffer()),q("syncPassword").value);preview();status("Review before applying.");});
 q("syncReview").onclick=e=>{const btn=e.target.closest("[data-policy]");if(!btn||!incoming)return;try{const local=prepareBrowserLedger(),check=mergeSyncLedgers(local,incoming);if(stableJSON(check.conflicts)!==signature){preview();status("Local data changed; review again.");return;}const result=mergeSyncLedgers(local,incoming,btn.dataset.policy);if(btn.dataset.policy==="reject"&&result.conflicts.length)throw Error("Review conflicts first");applyBrowserLedger(result.ledger);dialog.close();render();alert("Sync merged. Export an updated file to send changes back.");}catch(err){status(err.message);}};
 q("syncClose").onclick=()=>dialog.close();dialog.addEventListener("close",()=>dialog.remove());dialog.showModal();
}

// ─── State ────────────────────────────────────────────────────────────────────
const draftStorageKey = "moneylens.import-draft.v1";
const restoredDraft = readImportDraft();
const state = {
  tab: restoredDraft ? "import" : "dashboard",
  dashboardMonth: localDate().slice(0,7),
  receiptText: restoredDraft?.receiptText ?? "",
  draft: restoredDraft?.transaction ?? null,
  transactions: loadTransactions()
};

// A save may have succeeded immediately before the page closed.
if (state.draft && state.transactions.some(tx => tx.id === state.draft.id)) {
  state.draft = null;
  state.receiptText = "";
  state.tab = "orders";
  persistImportDraft();
}

function readImportDraft() {
  try {
    const draft = JSON.parse(localStorage.getItem(draftStorageKey));
    const tx = draft?.transaction;
    if (typeof draft?.receiptText !== "string" ||
        (tx !== null && (!tx || !syncUUID(tx.id) || !Array.isArray(tx.items)))) return null;
    return draft.receiptText || tx ? draft : null;
  } catch { return null; }
}

function persistImportDraft() {
  try {
    if (state.draft || state.receiptText) {
      localStorage.setItem(draftStorageKey, JSON.stringify({transaction:state.draft, receiptText:state.receiptText}));
    } else {
      localStorage.removeItem(draftStorageKey);
    }
  } catch {
    const status = globalThis.document?.getElementById("draftStatus");
    if (status) status.textContent = "Draft recovery is unavailable while device storage is blocked or full.";
  }
}

// ─── Persistence ──────────────────────────────────────────────────────────────
function uid() { return crypto.randomUUID(); }
function esc(v){return String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}

function localDate(d=new Date()){return [d.getFullYear(),String(d.getMonth()+1).padStart(2,"0"),String(d.getDate()).padStart(2,"0")].join("-");}

function purchaseDate(text){
  const months=["jan","feb","mar","apr","may","jun","jul","aug","sep","oct","nov","dec"];
  const valid=(y,m,d)=>{const x=new Date(+y,+m-1,+d);return x.getFullYear()===+y&&x.getMonth()===+m-1&&x.getDate()===+d?localDate(x):"";};
  const lines=String(text).split(/\n/);
  const candidates=[...lines.filter(l=>/\b(?:invoice|order|purchase|transaction|payment)\s*date\b/i.test(l)),...lines];
  for(const l of candidates){
    let m=l.match(/\b(\d{4})-(\d{1,2})-(\d{1,2})\b/);
    if(m){const d=valid(m[1],m[2],m[3]);if(d)return d;}
    m=l.match(/\b(\d{1,2})[\/.-](\d{1,2})[\/.-](\d{4})\b/);
    if(m){const d=valid(m[3],m[2],m[1]);if(d)return d;}
    m=l.match(/\b(\d{1,2})[\s-]+([a-z]{3,9})[\s,-]+(\d{4})\b/i);
    if(m){const n=months.indexOf(m[2].slice(0,3).toLowerCase());if(n>=0){const d=valid(m[3],n+1,m[1]);if(d)return d;}}
    m=l.match(/\b([a-z]{3,9})\s+(\d{1,2}),?\s+(\d{4})\b/i);
    if(m){const n=months.indexOf(m[1].slice(0,3).toLowerCase());if(n>=0){const d=valid(m[3],n+1,m[2]);if(d)return d;}}
  }
  return "";
}

function productObservation(item){
 const original=String(item.name??"").trim();
 if(!original||/^payment to\b/i.test(original)||!(Number(item.price)>0))return null;
 const quantity=Number(item.quantity??1);
 if(!Number.isFinite(quantity)||quantity<=0)return null;
 // Separate explicitly supplied pack size from pack count. Preserve brand/variant.
 const m=original.match(/\s*(?:(\d+)\s*[x×]\s*)?(\d+(?:\.\d+)?)\s*(kg|g|gm|grams?|ml|l|ltr|litres?|pcs?|pieces?|pack)\s*$/i);
 let name=original,unit="unspecified",size=quantity;
 if(m){let n=Number(m[2])*Number(m[1]||1);const u=m[3].toLowerCase();if(!n)return null;name=original.slice(0,m.index).trim();
   if(/^(g|gm|grams?)$/.test(u)){unit="kg";n/=1000;}else if(u==="kg"){unit="kg";}else if(u==="ml"){unit="L";n/=1000;}else if(/^(l|ltr|litres?)$/.test(u)){unit="L";}else if(u==="pack"){unit="pack";}else{unit="pc";}
   size=n*quantity;
 }
 name=String(item.productAlias||"").trim()||name;
 const norm=name.normalize("NFKC").toLowerCase().replace(/\s+/g," ").trim();
 if(!norm||!size)return null;
 // Missing pack size is kept distinct from measured observations.
 return {key:norm+"|"+unit,name,unit,price:Number(item.price)/size};
}

function unitQuote(item){
  const observation=productObservation(item);
  if(!observation || observation.unit==="unspecified")return null;
  const {name,unit,price}=observation;
  const group=String(item.productAlias||(/\bmakhana(?:s)?\b|\bfox nuts?\b/i.test(name)?"Makhana":/\bpaneer\b/i.test(name)?"Paneer":name)).trim();
  const base=unit==="kg"?"g":unit==="L"?"ml":unit;
  return {group,base,rate:price/(base==="g"||base==="ml"?1000:1)};
}

function rateText(rate,unit){
  const price=rate.toLocaleString("en-IN",{minimumFractionDigits:2,maximumFractionDigits:rate<0.1?4:2});
  return "₹"+price+" / "+unit;
}

function basketSummary(tx) {
  if(!tx.items?.length)return "";
  const r=tx.receipt, hasBill=validMoney(r?.subtotal)&&validMoney(r?.fees);
  const value=hasBill?Math.round(r.subtotal*100)+Math.round(r.fees*100):tx.items.reduce((s,i)=>s+Math.round(i.price*100),0);
  const delta=Math.round(tx.amount*100)-value;
  return `<details class="basket"><summary>${tx.items.length} ${tx.items.length===1?"item":"items"}${delta?' · '+fmt(Math.abs(delta)/100)+(delta>0?' above ':' below ')+(hasBill?'invoices':'items'):''}</summary>
    ${tx.items.map(i=>{
      const quote=unitQuote(i);
      return `<div class="basket-line"><span>${esc(i.name)}<small>${esc(i.quantity||1)} × ${fmt(i.price/(i.quantity||1))}${quote?" · "+rateText(quote.rate,quote.base):""}</small></span><b>${fmt(i.price)}</b></div>`;
    }).join("")}
    ${hasBill?`<div class="basket-line"><span>Invoice subtotal ${fmt(r.subtotal)}<small>Fees ${fmt(r.fees)}</small></span><b>${fmt(value/100)}</b></div>`:""}
    ${(r?.warnings||[]).map(w=>'<p>'+esc(w)+'</p>').join("")}
    <p>Payment counted once · ${fmt(tx.amount)}</p></details>`;
}

function priceGroups(rows){
  const groups=new Map();
  for(const tx of rows)for(const item of tx.items||[]){
    const quote=unitQuote(item);
    if(!quote)continue;
    const key=quote.group.toLowerCase()+"|"+quote.base;
    if(!groups.has(key))groups.set(key,[]);
    groups.get(key).push({...quote,name:item.name,merchant:tx.merchant,date:tx.date,amount:item.price,qty:item.quantity||1});
  }
  return [...groups.values()].map(group=>group.sort((a,b)=>a.rate-b.rate||String(b.date||"").localeCompare(String(a.date||""))))
    .sort((a,b)=>b.length-a.length||a[0].group.localeCompare(b[0].group));
}

function priceLab(){
  const groups=priceGroups(spendingRows());
  if(!groups.length)return `<section class="card unit-lab"><h2>Compare pack prices</h2><p>Enter a size like “Rice 500 g” and the line total when adding an item. Use a shared comparison name to group different brands.</p></section>`;
  return `<section class="card unit-lab">
    <div class="flex-title"><h2>Best value by item</h2><span class="eyebrow">All months</span></div>
    <div class="unit-tools"><input type="search" data-unit-search aria-label="Search purchases" placeholder="Search products">
      <button class="secondary" data-hundred aria-pressed="false">Per 100 g / ml</button></div>
    <div data-quotes></div><button class="pay-switch" data-show-more>Show all products</button>
    <p>Based on item prices before bill-level fees and discounts. Use the same comparison name to group brands. We compare weight, volume and pieces separately.</p></section>`;
}

function bindPriceLab(){
  const lab=document.querySelector(".unit-lab");
  if(!lab?.querySelector("[data-quotes]"))return;
  const groups=priceGroups(spendingRows()),search=lab.querySelector("[data-unit-search]"),toggle=lab.querySelector("[data-hundred]");
  function update(){
    const q=search.value.trim().toLowerCase();
    const filtered=groups.filter(g=>g.some(t=>(t.name+" "+t.group+" "+t.merchant).toLowerCase().includes(q)));
    const quotes=lab.querySelector("[data-quotes]"),more=lab.querySelector("[data-show-more]");
    more.hidden=filtered.length<=4;
    more.onclick=()=>{more.textContent=quotes.classList.toggle("expanded")?"Show fewer products":"Show all products";};
    quotes.innerHTML=filtered.map((group,index)=>{
      const best=group[0],high=group.at(-1),factor=toggle.getAttribute("aria-pressed")==="true"&&["g","ml"].includes(best.base)?100:1;
      const rate=t=>rateText(t.rate*factor,(factor===100?"100 ":"")+t.base);
      const savings=Math.round(100*(1-best.rate/high.rate));
      return `<details class="unit-group" ${index===0?"open":""}>
        <summary><span>${esc(best.group)} <small>${group.length} ${group.length===1?"line":"lines"}</small></span><b>${rate(best)}</b></summary>
        ${savings?`<p class="best-note">Lowest unit price · ${savings}% below the highest recorded</p>`:""}
        ${group.map(t=>`<div class="pack-row">
          <div><strong>${esc(t.name)}</strong><b>${rate(t)}</b></div>
          <div class="pack-scale"><i style="width:${100*t.rate/high.rate}%"></i></div>
          <small>${esc(t.merchant)} · ${esc(t.date)} · ${esc(t.qty)} ${t.qty===1?"pack":"packs"} · ${fmt(t.amount)}</small>
        </div>`).join("")}</details>`;
    }).join("")||"<p>No matching product with a measured size.</p>";
  }
  search.oninput=update;
  toggle.onclick=()=>{toggle.setAttribute("aria-pressed",String(toggle.getAttribute("aria-pressed")!=="true"));update();};
  update();
}

function validateExpense(tx){
 if(!String(tx.merchant||"").trim()||/^unknown$/i.test(tx.merchant.trim()))return "Enter the merchant name.";
 if(!/^\d{4}-\d{2}-\d{2}$/.test(tx.date||"")||purchaseDate(tx.date)!==tx.date)return "Choose the actual purchase date.";
 if(tx.time&&!/^([01]\d|2[0-3]):[0-5]\d$/.test(tx.time))return "Use a valid time.";
 if(!Number.isFinite(tx.amount)||tx.amount<=0)return "Enter a positive amount paid.";
 if((tx.items||[]).some(i=>!i.name.trim()||!Number.isFinite(i.price)||i.price<=0||!Number.isFinite(i.quantity)||i.quantity<=0))return "Each item needs a name, positive quantity and price.";
 return "";
}

function loadTransactions(){
 try{
  const raw=localStorage.getItem("moneylens.transactions");
  browserStorageSnapshot=raw;
  pendingZepto=[];pendingAmazon=[];
  if(raw===null){browserSyncRecords=[];browserStorageBlocked=false;return [];}
  const saved=JSON.parse(raw),rows=Array.isArray(saved)?saved:saved.format==="moneylens-local-1"?saved.transactions:null;
  if(!Array.isArray(rows))throw Error("Invalid stored transactions");
  if(saved.pendingAmazon!==undefined){
    if(!Array.isArray(saved.pendingAmazon)||!saved.pendingAmazon.every(MoneyLensAmazon.valid))throw Error("Invalid Amazon queue");
    pendingAmazon=saved.pendingAmazon;
  }
  if(saved.pendingZepto?.length){
    if(!Array.isArray(saved.pendingZepto)||!saved.pendingZepto.every(MoneyLensZepto.validPart))throw Error("Invalid invoice queue");
    pendingZepto=saved.pendingZepto;
  }
  browserSyncRecords=Array.isArray(saved)?[]:saved.records;
  if(!Array.isArray(browserSyncRecords)||browserSyncRecords.some(r=>!r||typeof r.id!=="string"||!Array.isArray(r.ancestors)))throw Error("Invalid stored revision history");
  browserStorageBlocked=false;
  const migrated=rows.map(tx=>({...tx,id:syncUUID(tx.id)?tx.id:uid(),date:purchaseDate(tx.date)||tx.date}));
  if(Array.isArray(saved)&&migrated.some((t,i)=>t.id!==rows[i].id))writeBrowserSnapshot(migrated);
  return migrated;
 }catch(e){browserStorageBlocked=true;browserSyncRecords=[];alert("Stored transactions could not be read. Existing storage has not been cleared.");return [];}
}


// ─── Learned rules (category layer 1) ────────────────────────────────────────
function learnedRules() {
  try {
    return new Map(JSON.parse(localStorage.getItem("moneylens.learned_categories") ?? "[]"));
  } catch { return new Map(); }
}

function fmt(n) { return "₹" + Number(n).toLocaleString("en-IN",{maximumFractionDigits:2}); }

// ─── Category inference ───────────────────────────────────────────────────────
const CATEGORY_RULES = [
  ["Subscriptions", ["netflix","spotify","prime video","disney","hotstar","apple tv","subscription","youtube premium","zee5"]],
  ["Transport",     ["uber","ola","metro","fuel","petrol","diesel","rapido","cab","auto","taxi","toll","parking"]],
  ["Bills",         ["cred","credit card","electricity","broadband","wifi","recharge","postpaid","prepaid","emi","insurance","rent"]],
  ["Beauty",        ["serum","toner","moisturiser","moisturizer","sunscreen","spf","face wash","cleanser","shampoo","conditioner","hair mask","hair oil","body wash","soap","scrub","lip balm","lipstick","foundation","mascara","eyeliner","kajal","nail polish","perfume","deodorant","salon","academy","haircut","kojic","glutathione","arbutin","niacinamide","retinol","dettol","handwash","sanitiser","sanitizer"]],
  ["Supplements",   ["protein","whey","casein","creatine","pre-workout","bcaa","amino","vitamin","multivitamin","omega","fish oil","magnesium","zinc","calcium","collagen","probiotic","moringa","ashwagandha","carbamide","almond","chia seed","flaxseed","makhana"]],
  ["Food",          ["swiggy","zomato","biryani","pizza","burger","sandwich","wrap","shawarma","kebab","tikka","grill","pasta","noodle","maggi","coffee","chai","tea","juice","smoothie","milkshake","lassi","paneer","roti","naan","paratha","dosa","idli","samosa","restaurant","cafe","bakery","meal","thali","snack","chocolate","biscuit","cookie","chips","popcorn","candy","ice cream","cake","pastry","dessert"]],
  ["Groceries",     ["blinkit","zepto","bigbasket","jiomart","dmart","instamart","milkbasket","persimmon","avocado","milk","curd","yogurt","butter","ghee","cheese","bread","egg","atta","flour","rice","dal","pulses","lentil","salt","sugar","oil","mustard","vinegar","sauce","ketchup","pickle","jam","honey","onion","potato","tomato","garlic","ginger","carrot","broccoli","cabbage","capsicum","cucumber","spinach","peas","mango","banana","apple","orange","lemon","coconut","litchi","lychee","grapes","watermelon","papaya","masala","spice","turmeric","cumin","coriander","pepper","oats","cornflakes","muesli","poha","detergent","dishwash","tissue","toilet paper","garbage bag"]],
  ["Clothing",      ["shirt","t-shirt","tshirt","top","blouse","kurta","jeans","trouser","pant","shorts","skirt","dress","saree","shoe","sandal","slipper","sneaker","boot","myntra","fabric","linen","cotton","polyester","stitch","tailor","ethnic","leggings","hoodie","sweater","jacket","coat","innerwear","socks","cap","hat"]],
  ["Electronics",   ["charger","cable","earphone","headphone","earbuds","laptop","keyboard","mouse","tablet","monitor","speaker","router","power bank","webcam","pen drive","hard drive","ram","ssd","gpu","processor"]],
  ["Medical",       ["medicine","tablet","capsule","syrup","drops","doctor","clinic","hospital","pharmacy","chemist","band aid","bandage","thermometer","bp monitor","glucometer","nebuliser"]],
  ["Fitness",       ["gym","yoga","workout","fitness","dumbbell","protein bar","sports","cricket","badminton","running shoe","cycle","treadmill","skipping rope"]],
  ["Travel",        ["hotel","flight","train","bus","makemytrip","goibibo","booking.com","airbnb","oyo","irctc","indigo","spicejet","vistara","inn","resort","hostel"]],
  ["Entertainment", ["movie","cinema","pvr","inox","concert","event","gaming","steam","bookmyshow","ticketing","amusement","comedy","standup"]],
  ["Education",     ["course","udemy","coursera","byju","unacademy","tuition","class","coaching","exam","test series","ncert","olympiad","school fee","college fee"]],
  ["Shopping",      ["amazon","flipkart","nykaa","bag","wallet","belt","watch","jewellery","mobile","book","stationery","pen","notebook","tape","lighter","measuring","decor","furniture","appliance","kitchenware","bedsheet","pillow","mattress"]],
];

// Exact on-device preferences win over merchant hints. Never learn an entire
// payment processor as a single shop when an individual address is available.
function merchantHint(value) {
  const name=merchantKey(value).replace(/[^a-z0-9]+/g," ");
  const hints=[
    [/\b(bata|skechers|crocs|metro shoes|adidas|puma|nike)\b/,"Clothing","Shoes & sneakers"],
    [/\b(superdry|azorte|zudio|westside|shoppers stop|pantaloons|uniqlo|myntra|zara|levis|hm|max fashion|ajio|fabindia|reliance trends)\b/,"Clothing"],
    [/\b(zepto|dmart|instamart|bigbasket|blinkit|reliance fresh|nature s basket|grocer\w*|kirana)\b/,"Groceries"],
    [/\b(cinnabon|bakery|bakers|desserts|theobroma|monginis|naturals ice cream)\b/,"Food","Bakery & desserts"],
    [/\b(starbucks|barista|cafe|coffee)\b/,"Food","Cafe & coffee"],
    [/\b(restaurant|eatery|canteen|mcdonalds|biryani|kfc|pizza|kitchen|subway|chai|food court|diner)\b/,"Food"],
    [/\b(irctc|indian railways)\b/,"Travel","IRCTC train tickets"],
    [/\b(indigo|air india|airasia|spicejet|akasa air|vistara|makemytrip|goibibo)\b/,"Travel"],
    [/\b(pmpml|bmtc|best bus|city bus|pune mahanagar parivahan|dtc bus|tsrtc)\b/,"Transport","Local bus"],
    [/\b(ola cabs|uber|rapido|metro rail|rickshaw)\b/,"Transport"],
    [/\b(chemist|pharmacy|medicose?|medicals|pharma|apollo pharmacy|netmeds|pharmeasy)\b/,"Medical","Medicines & pharmacy"],
    [/\b(openai|anthropic|chatgpt|perplexity)\b/,"Subscriptions","AI subscriptions"],
    [/\b(apple media|apple services|spotify|netflix|disney|hotstar|youtube premium)\b/,"Subscriptions"],
    [/\b(zerodha|groww|upstox|angel one|broking|securities|mutual fund)\b/,"Finance"],
    [/\b(urbanclap|urban company|housejoy|home cleaning)\b/,"Services"],
    [/\b(nutrition\w*|protein|supplements)\b/,"Supplements"],
    [/\b(amazon|flipkart|meesho|relianceretail\w*|reliance retail)\b/,"Shopping"]
  ];
  const match=hints.find(([re])=>re.test(name));
  return match && {category:match[1],subcategory:match[2]||null};
}
function merchantRule(key){
  const rules=personalView().merchants;
  return Array.isArray(rules) ? rules.find(rule=>rule?.key===merchantKey(key)) : null;
}
function merchantDefaults(name,key=name) {
  const rule=merchantRule(key);
  if(rule)return {merchant:rule.name||name,category:rule.category,subcategory:rule.subcategory||null,merchantRef:key,categoryConfirmed:true};
  const hint=inferCategoryWithConfidence(name);
  return {merchant:name,category:hint.category,subcategory:hint.subcategory||null,merchantRef:key};
}
function canRelabel(tx) {
  return !tx.creditKind&&!tx.liteTopUp&&!tx.liteSummaryCount&&!tx.upiPending&&!tx.cardRepayment;
}
function needsCategory(tx) {
  return canRelabel(tx)&&!tx.categoryConfirmed&&!tx.subcategory&&
    (tx.category==="Other" || (tx.category==="Shopping"&&(tx.source==="upiDeepLink"||tx.source==="upi"||!!merchantHint(tx.merchant)||String(tx.merchant).includes("@"))));
}
function showMerchantEditor(tx) {
  const key=merchantKey(tx.merchantRef||tx.merchant);
  const same=t=>canRelabel(t)&&merchantKey(t.merchantRef||t.merchant)===key;
  const count=state.transactions.filter(same).length;
  const dialog=document.createElement("dialog");
  dialog.className="expense-editor merchant-sheet";
  const hint=needsCategory(tx)?merchantHint(tx.merchant):null;
  const name=merchantRule(key)?.name||tx.merchant;
  dialog.innerHTML='<form class="expense-editor"><div class="flex-title"><h2>Edit merchant</h2><button type="button" class="secondary" data-cancel>Close</button></div>'+
    '<p class="page-subtitle">'+esc(tx.merchant)+' · '+fmt(tx.amount)+'</p>'+
    '<label>Display name<input required data-alias maxlength="160" value="'+esc(name)+'"></label>'+
    categoryFields(hint?.category||tx.category,hint?.subcategory||tx.subcategory)+
    '<label class="check-line"><input type="checkbox" data-remember '+(merchantRule(key)?"checked":"")+'>Remember for future payments to this merchant</label>'+
    (count>1?'<label class="check-line"><input type="checkbox" data-related>Apply to all '+count+' matching purchases</label>':'')+
    '<button class="primary">Save changes</button><p role="status"></p></form>';
  document.body.append(dialog);
  const form=dialog.querySelector("form");
  bindCategorySearch(form);
  dialog.querySelector("[data-cancel]").onclick=()=>dialog.close();
  dialog.onclose=()=>dialog.remove();
  dialog.showModal();
  form.onsubmit=e=>{
    e.preventDefault();
    const name=form.querySelector("[data-alias]").value.trim();
    if(!name)return;
    const category=form.querySelector("[data-category]").value,subcategory=form.querySelector("[data-subcategory]").value||null;
    const related=form.querySelector("[data-related]")?.checked;
    const remember=form.querySelector("[data-remember]").checked;
    const message=form.querySelector('[role="status"]');
    try {
      const next=state.transactions.map(t=>t.id===tx.id||related&&same(t)?
        {...t,merchantRef:t.merchantRef||t.merchant,merchant:name,category,subcategory,categoryConfirmed:true}:t);
      persistBrowserTransactions(next);
    } catch(error){message.textContent=error.message;return;}
    try {
      const p=readPersonalization();
      p.merchants=(p.merchants||[]).filter(rule=>rule.key!==key);
      if(remember)p.merchants.push({key,name,category,subcategory});
      localStorage.setItem("moneylens.personalization.v1",JSON.stringify(p));
    }catch{alert("Saved this purchase. There wasn’t enough storage to update the merchant preference.");}
    const review=document.getElementById("reviewOnly")?.getAttribute("aria-pressed")==="true";
    dialog.close();
    render();
    if(review)document.getElementById("reviewOnly")?.click();
  };
}

function inferCategoryWithConfidence(text) {
  const v = text.toLowerCase();
  for (const [kw, cat] of learnedRules()) {
    if (kw && v.includes(kw)) return { category: cat, confidence: "high" };
  }
  const merchant=merchantHint(text);
  if(merchant)return {...merchant,confidence:"medium"};
  if(v.includes("@")||/^(?:phonepe|bharatpe|paytm|upi)\s*(?:merchant)?$/i.test(v.trim()))return {category:"Other",confidence:"low"};
  const suggestion=suggestedDetail(text);if(suggestion)return {...suggestion,confidence:"medium"};
  const match = CATEGORY_RULES.find(([, words]) => words.some(w => (" "+v.replace(/[^a-z0-9]+/g," ")+" ").includes(" "+w+" ") || (w.length>3 && v.includes(w))));
  if (match) return { category: match[0], confidence: "medium" };
  if (/\b(lip |lash |brow |blush|contour|primer|concealer|highlighter|bronzer)\b/i.test(v)) return { category: "Beauty", confidence: "medium" };
  if (/\b(wash|clean|care|groom|hygien|lotion|gel|foam|spray|powder|wipe|pad|tampon|razor|blade)\b/i.test(v)) return { category: "Beauty", confidence: "medium" };
  if (/\b(capsule|tablet|syrup|drops|supplement|health|wellness|ayurved|herbal)\b/i.test(v)) return { category: "Supplements", confidence: "medium" };
  if (/\b(masala|pickle|papad|chutney|leaves|seeds?|nuts?|dry\s*fruit|roasted|organic)\b/i.test(v)) return { category: "Groceries", confidence: "medium" };
  if (/\b(wear|cloth|saree|kurta|fabric|dupatta|dhoti)\b/i.test(v)) return { category: "Clothing", confidence: "medium" };
  return { category: "Other", confidence: "low" };
}

function inferCategory(text) { return inferCategoryWithConfidence(text).category; }

function findDuplicate(candidate) {
  return state.transactions.find(tx =>
      (tx.creditKind||null) === (candidate.creditKind||null) && tx.merchant === candidate.merchant &&
      Math.round(tx.amount*100) === Math.round(candidate.amount*100) &&
      tx.date === candidate.date
  );
}

// ─── Analytics ────────────────────────────────────────────────────────────────
function purchaseAllocations(tx){
  const paid=Math.round(Number(tx.amount)*100);
  if(!Number.isSafeInteger(paid)||paid<=0)return [];
  const category=tx.category||"Other";
  const items=(tx.items||[]).filter(i=>Number.isFinite(i.price)&&i.price>0);
  const parts=items.map(i=>({category:i.category||category,subcategory:i.subcategory,cents:Math.round(i.price*100)}));
  const sum=parts.reduce((n,i)=>n+i.cents,0);
  if(sum>paid||!sum)return [{category,subcategory:tx.subcategory,cents:paid}];
  const bill=tx.receipt;
  if(paid>sum && validMoney(bill?.subtotal)&&validMoney(bill?.fees)){
    const unexplained=Math.max(0,Math.min(paid-sum,paid-Math.round(bill.subtotal*100)-Math.round(bill.fees*100)));
    if(unexplained)parts.push({category:"Other",subcategory:"Invoice difference",cents:unexplained});
    if(paid-sum>unexplained)parts.push({category,subcategory:"Fees and rounding",cents:paid-sum-unexplained});
  }else if(paid>sum)parts.push({category,subcategory:tx.subcategory,cents:paid-sum});
  return parts;
}
function totalsByCategory(rows=spendingRows()){
 const totals=new Map();
 const add=(cat,n)=>totals.set(cat,(totals.get(cat)||0)+n);
 for(const tx of rows)for(const part of purchaseAllocations(tx))add(part.category,part.cents);
 return [...totals].map(([id,value])=>{const meta=categoryMeta(id);return {id,name:meta.name,value:value/100,emoji:meta.emoji,color:meta.color};}).sort((a,b)=>b.value-a.value);
}

function totalsBySubcategory(transactions=spendingRows()){
 const totals=new Map(),add=(cat,sub,n)=>{const key=JSON.stringify([cat,sub||"Unspecified"]);totals.set(key,(totals.get(key)||0)+n);};
 for(const tx of transactions)for(const part of purchaseAllocations(tx))add(part.category,part.subcategory,part.cents);
 return [...totals].map(([key,amount])=>{const [category,subcategory]=JSON.parse(key);return {category,subcategory,amount:amount/100};}).sort((a,b)=>b.amount-a.amount);
}
function totalsByMerchant(rows=spendingRows()) {
  const totals = new Map();
  for (const tx of rows) totals.set(tx.merchant, (totals.get(tx.merchant) ?? 0) + tx.amount);
  return [...totals.entries()]
      .map(([name, value]) => ({ name, value, color: colorForMerchant(name) }))
      .sort((a, b) => b.value - a.value)
      .slice(0, 5);
}

// ─── Price-change insights ────────────────────────────────────────────────────
function computePriceInsights(transactions){
 const history=new Map();
 for(const tx of transactions)for(const item of tx.items||[]){
   const p=productObservation(item);if(!p)continue;
   if(!history.has(p.key))history.set(p.key,[]);
   history.get(p.key).push({...p,merchant:tx.merchant||"Unconfirmed merchant",date:tx.date||"",createdAt:tx.createdAt||"",transactionId:tx.id});
 }
 const alerts=[];
 for(const events of history.values()){
   const ordered=events.filter(e=>/^\d{4}-\d{2}-\d{2}$/.test(e.date)).sort((a,b)=>a.date.localeCompare(b.date)||a.createdAt.localeCompare(b.createdAt));
   if(new Set(ordered.map(e=>e.transactionId)).size<2)continue;
   const latest=ordered.at(-1),prev=[...ordered].reverse().find(e=>e.transactionId!==latest.transactionId);if(!prev)continue;
   alerts.push({itemName:latest.name,merchant:latest.merchant,prevPrice:prev.price,latestPrice:latest.price,pct:Math.round((latest.price-prev.price)/prev.price*100),unit:latest.unit,events:ordered});
 }
 return alerts.sort((a,b)=>Math.abs(b.pct)-Math.abs(a.pct));
}

// ─── Transaction row ──────────────────────────────────────────────────────────
// Icon and color are always derived from category — never from stored tx data.
function transactionRow(tx, showDelete = false) {
  const meta=categoryMeta(tx.category);
  const review=needsCategory(tx);
  const suggestion=review?merchantHint(tx.merchant):null;
  const label=review ? suggestion?"Review · "+categoryMeta(suggestion.category).name:"Choose category" : tx.subcategory||meta.name;
  const status=tx.cardRepayment?"Card repayment · debit only":tx.creditKind || (tx.upiPending?"UPI · Awaiting confirmation":tx.liteTopUp?"UPI Lite top-up":
    tx.liteSummaryCount?"Lite total · "+tx.liteSummaryCount+" payments":tx.liteFundingID?"Paid from UPI Lite":"");
  const date=tx.date||"Date needs confirmation";
  const detail=tx.liteTopUp?fmt(liteRemaining(tx))+" left":!showDelete&&tx.items?.length?tx.items.length+" items":tx.bankChannel;
  const icon=tx.creditKind?"↙":tx.liteSummaryCount?"◷":review?"?":meta.emoji;
  const color=tx.creditKind?"#74dfbc":review?"#ffbf75":meta.color;
  const chip=showDelete&&canRelabel(tx)?
    '<button class="category-pill '+(review?"review":"")+'" data-relabel="'+esc(tx.id)+'">'+esc(label)+'</button>':"";
  return '<div class="tx-row '+(tx.creditKind?"inflow":"")+'" data-id="'+esc(tx.id)+'">'+
    '<div class="tx-icon" style="background:'+color+'22;color:'+color+'">'+merchantIconMarkup(tx.merchant,icon)+'</div>'+
    '<div class="tx-meta"><strong>'+esc(tx.merchant||"Unconfirmed merchant")+'</strong>'+
      (status||!chip?'<span class="tx-category">'+esc(status||(review?"Uncategorised":label))+'</span>':"")+chip+
      '<span class="tx-date">'+esc(date+(tx.time?" · "+tx.time:"")+(detail?" · "+detail:""))+'</span></div>'+
    '<div class="tx-amount">'+(tx.creditKind?"+":tx.liteFundingID||tx.liteSummaryCount||tx.upiPending?"":"−")+fmt(tx.amount)+'</div>'+
    (showDelete&&!tx.upiPending?'<button data-delete="'+esc(tx.id)+'" aria-label="Delete transaction" class="tx-delete">×</button>':"")+
    '</div>';
}

// ─── Donut SVG (used in dashboard) ───────────────────────────────────────────
function renderDonut(categories, total) {
  const C = 2 * Math.PI * 42;
  let offset = 0;
  const circles = categories.map(cat => {
    const dash = total ? (cat.value / total) * C : 0;
    const circle = `<circle cx="55" cy="55" r="42" fill="none" stroke="${cat.color}" stroke-width="13"
      stroke-dasharray="${dash} ${C - dash}" stroke-dashoffset="${-offset}" />`;
    offset += dash;
    return circle;
  }).join("");
  return `
    <div class="donut-wrap" id="donutBtn" role="button" aria-label="View spending breakdown" tabindex="0" style="cursor:pointer">
      <svg width="110" height="110" role="img" aria-label="Spending by category">
        <circle cx="55" cy="55" r="42" fill="none" stroke="rgba(255,255,255,0.07)" stroke-width="13"></circle>
        <g transform="rotate(-90 55 55)">${circles}</g>
      </svg>
      <div class="donut-label">
        <strong>${fmt(total)}</strong>
        <span style="color:rgba(0,201,167,.8);font-size:7px;margin-top:2px">tap for details ↗</span>
      </div>
    </div>`;
}

// ─── Enhanced chart detail sheet ──────────────────────────────────────────────
// Opens when user taps the donut chart. Shows full financial breakdown:
// summary stats → donut (larger) → category bars with % → monthly trend →
// top items → quick links to insights → create custom category button.
function showChartDetailSheet(categories, total, transactions) {
  if (document.getElementById("chartSheet")) return;

  const sheet = document.createElement("div");
  sheet.id = "chartSheet";
  sheet.style.cssText = "position:fixed;inset:0;background:rgba(0,0,0,.72);z-index:1000;display:flex;align-items:flex-end;justify-content:center";

  // ── Summary stats
  const ordersCount = transactions.length;
  const merchantCount = new Set(transactions.map(t => t.merchant)).size;
  const avgOrder = ordersCount > 0 ? Math.round(total / ordersCount) : 0;
  const itemCount = transactions.reduce((s, t) => s + (t.items?.length ?? 0), 0);

  // ── Monthly trend
  const MONTH_ORDER = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"];
  const byMonth = new Map();
  for (const tx of transactions) {
    const month = /^\d{4}-\d{2}-\d{2}$/.test(tx.date||"") ? tx.date.slice(0,7) : "Unconfirmed";
    if (month && MONTH_ORDER.includes(month)) byMonth.set(month, (byMonth.get(month) ?? 0) + tx.amount);
  }
  const sortedMonths = [...byMonth.entries()].sort((a, b) => MONTH_ORDER.indexOf(a[0]) - MONTH_ORDER.indexOf(b[0]));
  const maxMonthVal = Math.max(...sortedMonths.map(m => m[1]), 1);

  // ── Top items (by unit price, across all transactions)
  const allItems = [];
  for (const tx of transactions) {
    for (const item of tx.items || []) {
      if (item.price > 0) allItems.push({ ...item, merchant: tx.merchant });
    }
  }
  const topItems = allItems.sort((a, b) => b.price - a.price).slice(0, 8);

  // ── Larger donut SVG (136px)
  const R = 52, CX = 68, CY = 68, SW = 16;
  const C2 = 2 * Math.PI * R;
  let off2 = 0;
  const circles2 = categories.map(cat => {
    const dash = total ? (cat.value / total) * C2 : 0;
    const circle = `<circle cx="${CX}" cy="${CY}" r="${R}" fill="none" stroke="${cat.color}" stroke-width="${SW}"
      stroke-dasharray="${dash.toFixed(2)} ${(C2 - dash).toFixed(2)}" stroke-dashoffset="${(-off2).toFixed(2)}" />`;
    off2 += dash;
    return circle;
  }).join("");

  const donutHtml = `
    <div style="display:flex;justify-content:center;margin:12px 0 16px">
      <div style="position:relative;width:136px;height:136px">
        <svg width="136" height="136" viewBox="0 0 136 136">
          <circle cx="${CX}" cy="${CY}" r="${R}" fill="none" stroke="rgba(255,255,255,.07)" stroke-width="${SW}"></circle>
          <g transform="rotate(-90 ${CX} ${CY})">${circles2}</g>
        </svg>
        <div style="position:absolute;inset:0;display:grid;place-content:center;text-align:center;line-height:1.15">
          <strong style="font-size:15px;color:#f0f2f5">${fmt(total)}</strong>
          <span style="font-size:8px;color:rgba(240,242,245,.46)">all time</span>
        </div>
      </div>
    </div>`;

  // ── Category bars
  const catBarsHtml = categories.map(cat => {
    const pct = total ? ((cat.value / total) * 100).toFixed(1) : 0;
    return `
      <div style="display:flex;align-items:center;gap:8px;margin-bottom:10px">
        <span style="font-size:16px;width:22px;text-align:center;flex-shrink:0">${esc(cat.emoji)}</span>
        <span style="font-size:11px;color:rgba(240,242,245,.72);width:84px;flex-shrink:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${esc(cat.name)}</span>
        <div style="flex:1;height:5px;background:rgba(255,255,255,.08);border-radius:3px;overflow:hidden">
          <div style="height:100%;width:${pct}%;background:${cat.color};border-radius:3px;transition:width .4s ease"></div>
        </div>
        <span style="font-size:9px;color:rgba(240,242,245,.4);width:34px;text-align:right;flex-shrink:0">${pct}%</span>
        <span style="font-size:11px;font-weight:650;color:#f0f2f5;width:56px;text-align:right;flex-shrink:0">${fmt(cat.value)}</span>
      </div>`;
  }).join("");

  // ── Monthly trend bars (horizontal)
  const trendHtml = sortedMonths.length >= 2
      ? sortedMonths.map(([month, val]) => `
        <div style="display:flex;align-items:center;gap:8px;margin-bottom:7px">
          <span style="font-size:10px;color:rgba(240,242,245,.46);width:28px;flex-shrink:0">${esc(month)}</span>
          <div style="flex:1;height:8px;background:rgba(255,255,255,.07);border-radius:4px;overflow:hidden">
            <div style="height:100%;width:${Math.round((val / maxMonthVal) * 100)}%;background:${TEAL};border-radius:4px"></div>
          </div>
          <span style="font-size:11px;font-weight:650;color:#f0f2f5;width:60px;text-align:right;flex-shrink:0">${fmt(val)}</span>
        </div>`).join("")
      : `<p style="font-size:11px;color:rgba(240,242,245,.4);margin:4px 0">Add orders from multiple months to see monthly trends here.</p>`;

  // ── Top items list
  const topItemsHtml = topItems.length
      ? topItems.map(item => {
        const meta = categoryMeta(item.category);
        return `
          <div style="display:flex;align-items:center;gap:8px;padding:6px 0;border-top:.5px solid rgba(255,255,255,.06)">
            <span style="font-size:15px;flex-shrink:0">${esc(meta.emoji)}</span>
            <div style="min-width:0;flex:1">
              <div style="font-size:11px;color:#f0f2f5;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${esc(item.name)}</div>
              <div style="font-size:9px;color:rgba(240,242,245,.4)">${esc(item.merchant)} · ${esc(meta.name)}</div>
            </div>
            <span style="font-size:12px;font-weight:700;color:#f0f2f5;flex-shrink:0">${fmt(item.price)}</span>
          </div>`;
      }).join("")
      : `<p style="font-size:11px;color:rgba(240,242,245,.4);margin:4px 0">No itemized orders yet. Add items to an expense to see top purchases.</p>`;

  sheet.innerHTML = `
    <div style="background:#0e1220;border-radius:18px 18px 0 0;padding:0 16px 36px;width:min(100%,430px);max-height:90vh;overflow-y:auto">

      <!-- Drag handle -->
      <div style="width:36px;height:4px;background:rgba(255,255,255,.2);border-radius:2px;margin:10px auto 0"></div>

      <!-- Header -->
      <div style="display:flex;justify-content:space-between;align-items:center;padding:14px 0 0">
        <span style="font-size:14px;font-weight:700;color:#f0f2f5">Spending breakdown</span>
        <button id="closeChartSheet" style="background:rgba(255,255,255,.1);border:none;color:#f0f2f5;border-radius:50%;width:26px;height:26px;font-size:14px;cursor:pointer;display:flex;align-items:center;justify-content:center">✕</button>
      </div>

      <!-- 4-stat grid -->
      <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:6px;margin:12px 0">
        ${[
    [fmt(total),    "Total"],
    [ordersCount,   "Orders"],
    [merchantCount, "Merchants"],
    [itemCount,     "Line items"],
  ].map(([v, l]) => `
          <div style="background:rgba(255,255,255,.05);border-radius:9px;padding:7px 4px;text-align:center">
            <strong style="display:block;font-size:12px;color:#f0f2f5;line-height:1.2">${v}</strong>
            <span style="font-size:8px;color:rgba(240,242,245,.46)">${l}</span>
          </div>`).join("")}
      </div>

      <!-- Large donut -->
      ${donutHtml}

      <!-- Category section -->
      <div style="font-size:10px;font-weight:650;text-transform:uppercase;letter-spacing:.5px;color:rgba(240,242,245,.46);margin-bottom:10px">By category</div>
      ${catBarsHtml}

      <!-- Monthly trend -->
      <div style="font-size:10px;font-weight:650;text-transform:uppercase;letter-spacing:.5px;color:rgba(240,242,245,.46);margin:16px 0 10px">Monthly spend</div>
      ${trendHtml}

      <!-- Avg order insight -->
      ${avgOrder > 0 ? `
      <div style="background:rgba(0,201,167,.07);border:.5px solid rgba(0,201,167,.2);border-radius:10px;padding:10px 12px;margin:16px 0 4px;display:flex;align-items:center;gap:10px">
        <span style="font-size:20px">📊</span>
        <div>
          <div style="font-size:12px;font-weight:600;color:#f0f2f5">Avg order: ${fmt(avgOrder)}</div>
          <div style="font-size:10px;color:rgba(240,242,245,.5)">across ${ordersCount} orders from ${merchantCount} merchant${merchantCount !== 1 ? "s" : ""}</div>
        </div>
      </div>` : ""}

      <!-- Top purchases -->
      <div style="font-size:10px;font-weight:650;text-transform:uppercase;letter-spacing:.5px;color:rgba(240,242,245,.46);margin:16px 0 4px">Top purchases</div>
      ${topItemsHtml}

      <!-- Create custom category CTA -->
      <button id="openAddCategoryFromSheet" style="width:100%;margin-top:20px;padding:11px;background:rgba(0,201,167,.08);border:.5px solid rgba(0,201,167,.3);border-radius:10px;color:#00C9A7;font-size:12px;font-weight:700;cursor:pointer">
        + Create custom category
      </button>
    </div>`;

  document.body.appendChild(sheet);

  document.getElementById("closeChartSheet").addEventListener("click", () => {
    document.body.removeChild(sheet);
  });
  sheet.addEventListener("click", e => {
    if (e.target === sheet) document.body.removeChild(sheet);
  });
  document.getElementById("openAddCategoryFromSheet")?.addEventListener("click", () => {
    document.body.removeChild(sheet);
    showAddCategoryModal();
  });
}

// ─── Custom category creation modal ──────────────────────────────────────────
function showAddCategoryModal() {
  if (document.getElementById("addCatModal")) return;

  let selectedEmoji = "📦";
  let selectedColor = "#06B6D4";

  const modal = document.createElement("div");
  modal.id = "addCatModal";
  modal.style.cssText = "position:fixed;inset:0;background:rgba(0,0,0,.72);z-index:2000;display:flex;align-items:flex-end;justify-content:center";

  modal.innerHTML = `
    <div style="background:#0e1220;border-radius:18px 18px 0 0;padding:0 16px 36px;width:min(100%,430px);max-height:85vh;overflow-y:auto">

      <div style="width:36px;height:4px;background:rgba(255,255,255,.2);border-radius:2px;margin:10px auto 0"></div>

      <div style="display:flex;justify-content:space-between;align-items:center;padding:14px 0 14px">
        <span style="font-size:14px;font-weight:700;color:#f0f2f5">Create category</span>
        <button id="closeAddCat" style="background:rgba(255,255,255,.1);border:none;color:#f0f2f5;border-radius:50%;width:26px;height:26px;font-size:14px;cursor:pointer">✕</button>
      </div>

      <!-- Live preview -->
      <div id="catPreview" style="display:flex;align-items:center;gap:10px;background:rgba(255,255,255,.05);border-radius:12px;padding:10px 12px;margin-bottom:16px">
        <div id="previewIcon" style="width:38px;height:38px;border-radius:10px;background:${selectedColor}22;display:grid;place-items:center;font-size:20px;flex-shrink:0">${selectedEmoji}</div>
        <div>
          <div id="previewName" style="font-size:13px;font-weight:600;color:#f0f2f5">New category</div>
          <div style="font-size:10px;color:rgba(240,242,245,.4)">Preview</div>
        </div>
      </div>

      <!-- Name input -->
      <div style="font-size:10px;color:rgba(240,242,245,.46);margin-bottom:5px">Name</div>
      <input id="catNameInput" type="text" placeholder="e.g. Dining Out, Hobbies, Pets…" maxlength="20"
        style="width:100%;background:rgba(255,255,255,.06);border:.5px solid rgba(255,255,255,.15);border-radius:8px;color:#f0f2f5;padding:8px 10px;font-size:12px;margin-bottom:16px;box-sizing:border-box;outline:none" />

      <!-- Emoji picker -->
      <div style="font-size:10px;color:rgba(240,242,245,.46);margin-bottom:8px">Icon</div>
      <div id="emojiPicker" style="display:flex;flex-wrap:wrap;gap:5px;margin-bottom:16px">
        ${EMOJI_PALETTE.map(e => `
          <button data-emoji="${e}" style="width:36px;height:36px;border-radius:8px;border:1.5px solid ${e === selectedEmoji ? "#00C9A7" : "transparent"};background:rgba(255,255,255,.06);font-size:18px;cursor:pointer;display:grid;place-items:center;transition:border-color .15s">${e}</button>
        `).join("")}
      </div>

      <!-- Color picker -->
      <div style="font-size:10px;color:rgba(240,242,245,.46);margin-bottom:8px">Color</div>
      <div id="colorPicker" style="display:flex;flex-wrap:wrap;gap:7px;margin-bottom:20px">
        ${COLOR_PALETTE_CUSTOM.map(c => `
          <button data-color="${c}" style="width:28px;height:28px;border-radius:50%;background:${c};border:2.5px solid ${c === selectedColor ? "#ffffff" : "transparent"};cursor:pointer;transition:border-color .15s"></button>
        `).join("")}
      </div>

      <button id="saveCatBtn" style="width:100%;background:#00C9A7;color:#080b14;border:0;border-radius:10px;padding:12px;font-size:13px;font-weight:700;cursor:pointer">Create category</button>
    </div>`;

  document.body.appendChild(modal);

  // Live name preview
  document.getElementById("catNameInput").addEventListener("input", e => {
    const v = e.target.value.trim() || "New category";
    document.getElementById("previewName").textContent = v;
  });

  // Emoji selection
  modal.querySelectorAll("[data-emoji]").forEach(btn => {
    btn.addEventListener("click", () => {
      selectedEmoji = btn.dataset.emoji;
      modal.querySelectorAll("[data-emoji]").forEach(b => {
        b.style.borderColor = b.dataset.emoji === selectedEmoji ? "#00C9A7" : "transparent";
      });
      const pIcon = document.getElementById("previewIcon");
      pIcon.textContent = selectedEmoji;
    });
  });

  // Color selection
  modal.querySelectorAll("[data-color]").forEach(btn => {
    btn.addEventListener("click", () => {
      selectedColor = btn.dataset.color;
      modal.querySelectorAll("[data-color]").forEach(b => {
        b.style.borderColor = b.dataset.color === selectedColor ? "#ffffff" : "transparent";
      });
      const pIcon = document.getElementById("previewIcon");
      pIcon.style.background = selectedColor + "22";
    });
  });

  const close = () => document.body.removeChild(modal);
  document.getElementById("closeAddCat").addEventListener("click", close);
  modal.addEventListener("click", e => { if (e.target === modal) close(); });

  document.getElementById("saveCatBtn").addEventListener("click", () => {
    const name = document.getElementById("catNameInput").value.trim();
    if (!name) {
      document.getElementById("catNameInput").style.borderColor = "rgba(239,68,68,.6)";
      document.getElementById("catNameInput").focus();
      return;
    }
    const id = name.replace(/\s+/g, "_");
    if (allCategories().find(c => c.id === id)) {
      document.getElementById("catNameInput").style.borderColor = "rgba(239,68,68,.6)";
      return;
    }
    saveCustomCategory({ id, name, emoji: selectedEmoji, color: selectedColor });
    close();
    render();
  });
}

// ─── Dashboard ────────────────────────────────────────────────────────────────
// Bank alerts report daily Lite totals. Itemised Lite payments replace that
// day's summary paise for paise without creating a second bank debit.
function spendingFor(rows) {
  const items=rows.filter(t=>!t.creditKind&&!t.liteTopUp&&!t.upiPending&&!t.cardRepayment);
  const allocated=new Map();
  for(const t of items)if(t.liteFundingID)allocated.set(t.date,(allocated.get(t.date)||0)+Math.round(t.amount*100));
  return items.flatMap(t=>{
    if(!t.liteSummaryCount)return [t];
    const used=allocated.get(t.date)||0,total=Math.round(t.amount*100);
    allocated.set(t.date,Math.max(0,used-total));
    return total>used?[{...t,amount:(total-used)/100}]:[];
  });
}
function spendingRows() { return spendingFor(state.transactions); }

function parseRupees(text) {
  const value = String(text).trim();
  if (!/^\d+(?:[.,]\d{0,2})?$/.test(value)) return null;
  const amount = Number(value.replace(",", "."));
  return validMoney(amount) ? amount : null;
}

function liteRemaining(topUp, editingID) {
  const used = state.transactions.filter(tx => tx.id !== editingID && tx.liteFundingID === topUp.id)
    .reduce((sum, tx) => sum + Math.round(tx.amount * 100), 0);
  return (Math.round(topUp.amount * 100) - used) / 100;
}

function liteFundingField(tx) {
  const topUps = state.transactions.filter(row => row.liteTopUp && row.id !== tx.id &&
    (row.id === tx.liteFundingID || liteRemaining(row, tx.id) > 0));
  if (!topUps.length) return "";
  return `<label>Paid from<select data-lite-funding>
    <option value="">Bank / other</option>
    ${topUps.map(row => `<option value="${esc(row.id)}" ${row.id===tx.liteFundingID?"selected":""}>${esc(row.merchant)} · ${esc(row.date)} · ${fmt(liteRemaining(row,tx.id))} left</option>`).join("")}
    </select></label>`;
}

function liteTopUpEditor(tx, mode) {
  return `<form class="expense-editor" data-expense-mode="${mode}" data-expense-id="${esc(tx.id)}" data-lite-topup>
    <div class="expense-fields">
      <label>Bank or wallet label<input data-merchant value="${esc(tx.merchant)}" required></label>
      <label>Top-up date<input data-date type="date" value="${esc(tx.date)}" required></label>
      <label>Amount loaded ₹<input data-amount inputmode="decimal" value="${esc(tx.draftAmount ?? (tx.amount || ""))}" required></label>
    </div>
    <p>History records this as a debit. Purchases funded by it count as spending when they happen.</p>
    <button class="primary" type="submit">Save top-up</button></form>`;
}

function pendingPaymentActions(tx) {
  if (!tx.upiPending) return "";
  return `<div class="pending-review">
    <p>Check ${esc(tx.paymentApp||"your UPI app")} history, including UPI Lite. If it’s processing or you’re unsure, leave this pending.</p>
    ${liteFundingField(tx)}
    <div class="actions">
      <button class="secondary" data-pay-confirm="${esc(tx.id)}">Confirmed paid</button>
      <button class="secondary" data-pay-discard="${esc(tx.id)}">Failed or never sent</button>
    </div></div>`;
}

// Older versions stored a reusable URL. Read its reference for duplicate
// checks but never navigate to it. A new attempt always starts from a new scan.
function paymentReference(tx){
  return tx.upiReference || (tx.upiRequest && parsePaymentQR(tx.upiRequest)?.query.get("tr")) || "";
}
function paymentConflict(rows,payment,amount,now=Date.now()){
  const reference=payment.query.get("tr");
  const address=payment.address.toLowerCase();
  const name=payment.name.trim().toLowerCase();
  for(const tx of rows){
    if(tx.creditKind||tx.liteTopUp||tx.liteSummaryCount)continue;
    const sameRecipient=[tx.merchantRef,tx.merchant].some(v=>v?.toLowerCase()===address);
    const sameName=tx.merchant?.trim().toLowerCase()===name;
    if(reference && reference===paymentReference(tx) && (sameRecipient||sameName))
      return {tx,reason:"reference"};
    if(Math.round(tx.amount*100)!==Math.round(amount*100))continue;
    const recent=now-tx.upiStartedAt<300000;
    if(tx.upiPending && (sameRecipient||sameName||recent))return {tx,reason:"pending"};
    if(!tx.upiPending && recent && (sameRecipient||sameName))return {tx,reason:"recent"};
  }
  return null;
}

// Bharat QR is an EMV merchant-presented payload, not a URI. Parse only
// bounded, unambiguous templates. Never pass the other payment rails to UPI.
function qrFields(text) {
  const fields = new Map();
  for (let i=0; i<text.length;) {
    const header=text.slice(i,i+4);
    if (!/^\d{4}$/.test(header)) return null;
    const tag=header.slice(0,2), size=Number(header.slice(2));
    i+=4;
    if (!size || i+size>text.length || fields.has(tag)) return null;
    fields.set(tag,text.slice(i,i+size));
    i+=size;
  }
  return fields;
}

function bharatUPILink(raw) {
  if (!/^000201[ -~]*6304[0-9a-f]{4}$/i.test(raw)) return null;
  // EMV CRC-16/CCITT-FALSE covers the checksum field header, excluding its value.
  let crc=0xffff;
  for (const c of raw.slice(0,-4)) {
    crc^=c.charCodeAt(0)<<8;
    for(let bit=0;bit<8;bit++)crc=((crc<<1)^((crc&0x8000)?0x1021:0))&0xffff;
  }
  if (crc!==parseInt(raw.slice(-4),16)) return null;
  const fields=qrFields(raw);
  if (!fields || fields.get("63")!==raw.slice(-4) || fields.get("53")!=="356" ||
      fields.get("58")!=="IN" || !["11","12"].includes(fields.get("01")) ||
      ["55","56","57"].some(id=>fields.has(id))) return null;
  const account=qrFields(fields.get("26")||"");
  const name=fields.get("59")?.trim(), category=fields.get("52");
  if (account?.get("00")!=="A000000524" || !account.has("01") || account.size!==2 ||
      !name || !/^\d{4}$/.test(category)) return null;
  const params=new URLSearchParams({pa:account.get("01"),pn:name,mc:category,cu:"INR"});
  const amount=fields.get("54");
  if (amount && (!/^\d+(?:\.\d{1,2})?$/.test(amount) || !parseRupees(amount))) return null;
  if (amount) params.set("am",amount);
  if (fields.has("27")) {
    const reference=qrFields(fields.get("27"));
    if (reference?.get("00")!=="A000000524" || !/^[A-Za-z0-9._-]{1,64}$/.test(reference.get("01")||"")) return null;
    params.set("tr",reference.get("01"));
    // This is optional merchant metadata. MoneyLens never visits the URL.
    if (reference.has("02")) {
      const url=reference.get("02");
      if (!/^https:\/\/[!-~]+$/i.test(url)) return null;
      try {
        const parsed=new URL(url);
        if (parsed.username || parsed.password) return null;
      } catch { return null; }
      params.set("url",url);
    }
  }
  if (fields.get("01")==="12" && (!amount || !params.has("tr"))) return null;
  return "upi://pay?"+params;
}

function parsePaymentQR(input) {
  if(typeof input!=="string")return null;
  const raw = input.trim();
  if (raw.length > 8192 || /[\u0000-\u001f\u007f]/.test(raw)) return null;
  if (raw.startsWith("000201")) {
    const link=bharatUPILink(raw);
    return link ? parsePaymentQR(link) : null;
  }
  const isAddress = value => /^[a-z0-9._-]+@[a-z0-9._-]+$/i.test(value);
  if (isAddress(raw)) return {query:new URLSearchParams({pa:raw}), address:raw, name:raw, amount:null};
  let url;
  try { url = new URL(raw); } catch { return null; }
  if (url.protocol !== "upi:" || url.hostname !== "pay" || !["", "/"].includes(url.pathname) ||
      url.username || url.password || url.port || url.hash) return null;
  const query = url.searchParams;
  const paymentFields = ["pa","pn","am","cu","sign","tr","url"];
  for (const [key,value] of query) {
    if (!/^[a-z0-9_.-]+$/i.test(key) || value.includes("\ufffd")) return null;
    if (key==="url" && value) {
      let invoice;
      try { invoice=new URL(value); } catch { return null; }
      if(!/^https:\/\//i.test(value)||invoice.username||invoice.password)return null;
    }
    if (paymentFields.includes(key.toLowerCase()) && (key!==key.toLowerCase()||query.getAll(key).length!==1)) return null;
    if (/[\u0000-\u001f\u007f\u202a-\u202e\u2066-\u2069]/.test(value)) return null;
  }
  const address = query.get("pa") || "";
  // Many static merchant codes encode an open amount as zero.
  const fixed = query.has("am") && !/^0+(?:\.0{1,2})?$/.test(query.get("am"));
  const amount = fixed ? parseRupees(query.get("am")) : null;
  if (!isAddress(address) || (fixed && (!amount || query.get("am").includes(","))) ||
      (query.has("cu") && query.get("cu") !== "INR")) return null;
  return {query, address, name:query.get("pn")?.trim() || address, amount, originalQuery:url.search};
}

function paymentHandoff(payment, amount, app) {
  if (!payment || !validMoney(amount) || amount <= 0 ||
      (payment.amount !== null && payment.amount !== amount)) return null;
  const scheme = app === "gpay" ? "gpay://upi/pay" : "upi://pay";
  // Do not re-encode merchant references, signatures or invoice URLs.
  if (payment.originalQuery && (payment.query.has("sign") || payment.amount !== null)) {
    return scheme + payment.originalQuery;
  }
  const query = new URLSearchParams(payment.query);
  if (payment.amount === null) query.set("am",amount.toFixed(2));
  if (!query.get("pn")?.trim()) query.set("pn",payment.address);
  if (!query.has("cu")) query.set("cu","INR");
  if (!payment.originalQuery && !query.get("tr")) query.set("tr",uid().replaceAll("-",""));
  return scheme + "?" + query.toString().replaceAll("+","%20");
}

// Load the second decoder only when the lightweight scan fails. Always use
// the bundled reader and binary, including when running offline from Home Screen.
let denseReader;
function getDenseReader() {
  if (!denseReader) denseReader=(async()=>{
    if (!window.ZXingWASM) await loadScript("./vendor/zxing.js");
    const response=await fetch("./vendor/zxing_reader.wasm",{mode:"same-origin"});
    if (!response.ok) throw Error("QR reader unavailable");
    const wasmBinary=new Uint8Array(await response.arrayBuffer());
    const reader=window.ZXingWASM;
    await reader.prepareZXingModule({overrides:{wasmBinary},fireImmediately:true});
    return reader;
  })().catch(error=>{denseReader=undefined;throw error;});
  return denseReader;
}

function showScanPay() {
  const dialog = document.createElement("dialog");
  dialog.className = "expense-editor upi-dialog";
  dialog.innerHTML = `<div class="flex-title"><h2>Scan and Pay</h2><button type="button" class="secondary" data-pay-close>Close</button></div>
    <div data-capture>
      <button type="button" class="scan-live" data-camera>
        <svg aria-hidden="true" width="48" height="48" viewBox="0 0 48 48" fill="none" stroke="currentColor" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">
          <path d="M4 14V5h10m20 0h10v9M4 34v9h10m20 0h10v-9M12 12h8v8h-8zM28 12h8v8h-8zM12 28h8v8h-8zM28 28h4v5h4m-8 3h1"/><path class="scan-beam" d="M3 24h42"/>
        </svg>
        <span>Scan with camera<small>Review in Google Pay</small></span><span aria-hidden="true">↗</span>
      </button>
      <div class="actions">
        <label class="secondary file-button">Take QR photo<input type="file" data-qr-camera accept="image/*" capture="environment"></label>
        <label class="secondary file-button">Choose QR photo<input type="file" data-qr-file accept="image/*"></label>
      </div>
      <p>iPhone may ask again for live access. Take a photo to scan once instead.</p>
      <video hidden playsinline muted aria-label="UPI QR camera preview"></video>
      <label>Or enter the recipient’s UPI ID<input data-pay-input autocapitalize="none" autocomplete="off" spellcheck="false" placeholder="shop@bank"></label>
    </div>
    <strong data-payee></strong>
    <label>Amount ₹<input data-pay-amount inputmode="decimal" required></label>
    <p role="status" data-pay-status aria-live="polite"></p>
    <a class="primary" data-handoff>Open Google Pay</a>
    <button type="button" class="pay-switch" data-switch-pay hidden>Use another UPI app</button>
    <button type="button" class="secondary" data-copy hidden>Copy UPI ID</button>
    <button type="button" class="secondary" data-finish hidden>Review pending payment</button>`;
  document.body.append(dialog);
  const field = name => dialog.querySelector("[data-" + name + "]");
  const video = dialog.querySelector("video");
  const canvas = document.createElement("canvas");
  const context = canvas.getContext("2d", {willReadFrequently:true});
  const status = message => { field("pay-status").textContent = message; };
  let stream, timer, scanRequest = 0, payment, pending;
  const launch = field("handoff"), amountInput = field("pay-amount");
  let app = "gpay";
  const appName = () => app === "gpay" ? "Google Pay" : "UPI app";
  function refreshLink() {
    const url = paymentHandoff(payment, parseRupees(amountInput.value), app);
    field("switch-pay").hidden = !payment;
    field("switch-pay").textContent = app==="gpay" ? "Use another UPI app" : "Use Google Pay";
    launch.textContent = "Open " + appName();
    if (url) launch.href = url;
    else launch.removeAttribute("href");
    launch.setAttribute("aria-disabled",String(!url));
    field("copy").hidden = !payment;
  }
  function lockAttempt(tx,message) {
    stopCamera();
    pending=tx;
    launch.removeAttribute("href");
    launch.setAttribute("aria-disabled","true");
    field("capture").hidden=field("switch-pay").hidden=field("copy").hidden=true;
    amountInput.readOnly=true;
    field("finish").hidden=false;
    field("finish").textContent="Check in History";
    status(message);
  }
  function submitPayment(){
    if(pending || !launch.hasAttribute("href") || !payment || document.hidden || !dialog.open)return;
    const amount=parseRupees(amountInput.value);
    const conflict=paymentConflict(state.transactions,payment,amount);
    if(conflict){
      const {tx,reason}=conflict;
      if(reason!=="recent"){
        lockAttempt(tx,reason==="reference"?"This payment reference was already used. Check your payment history before requesting a fresh QR.":
          "A similar payment is still pending. Check your payment app before paying again.");
        return;
      }
      if(!confirm("You recently recorded this payment as successful. Have you checked your UPI history and confirmed this is a separate purchase?"))return;
    }
    const reference=payment.query.get("tr")||undefined;
    if(reference && reference===sessionStorage.getItem("moneylens.closed-upi-reference")){
      status("This request was closed. Ask for a new QR and check your UPI history first.");
      launch.removeAttribute("href");
      launch.setAttribute("aria-disabled","true");
      return;
    }
    const tx={id:uid(),...merchantDefaults(payment.name,payment.address),date:localDate(),amount,
      items:[],source:"upiDeepLink",paymentApp:appName(),upiPending:true,upiStartedAt:Date.now(),upiReference:reference};
    const destination=launch.href;
    try { persistBrowserTransactions([tx,...state.transactions]); }
    catch(error){status("Payment not opened. "+error.message);return;}
    lockAttempt(tx,"Check "+appName()+" history, including UPI Lite, before paying again. If the request failed without a debit, ask for a fresh QR.");
    try { window.location.assign(destination); }
    catch { status("Couldn’t open the payment app. Check payment history first. If nothing was sent, close the attempt in History and scan a fresh QR."); }
  }
  launch.onclick=event=>{event.preventDefault();submitPayment();};
  field("finish").onclick = () => dialog.close();
  field("copy").onclick = async () => {
    try { await navigator.clipboard.writeText(payment.address); status("UPI ID copied. Check the recipient in your payment app."); }
    catch { status("Copy this UPI ID manually · " + payment.address); }
  };
  field("switch-pay").onclick = () => { app = app==="gpay" ? "upi" : "gpay"; refreshLink(); };
  amountInput.oninput = refreshLink;
  function stopCamera() {
    field("camera").disabled=false;
    scanRequest++;
    clearTimeout(timer);
    stream?.getTracks().forEach(track => track.stop());
    stream = undefined;
    video.srcObject = null;
    video.hidden = true;
  }
  function pixels(source,width,height,limit,crop=false) {
    const w=crop?Math.min(width,limit):width, h=crop?Math.min(height,limit):height;
    const scale=Math.min(1,limit/Math.max(w,h));
    canvas.width=Math.max(1,Math.round(w*scale));
    canvas.height=Math.max(1,Math.round(h*scale));
    context.drawImage(source,(width-w)/2,(height-h)/2,w,h,0,0,canvas.width,canvas.height);
    return context.getImageData(0,0,canvas.width,canvas.height);
  }
  function active(request) {
    return request===scanRequest && dialog.open && !field("capture").hidden && !document.hidden;
  }
  async function decode(source,width,height,request) {
    const small=pixels(source,width,height,720);
    const fast=window.jsQR(small.data,small.width,small.height);
    if (fast?.data) return fast.data;
    const reader=await getDenseReader();
    if (!active(request)) return;
    // A 720px preview may leave fewer than two pixels per QR module on a
    // monitor. Retry at source resolution with a bounded canvas on iPhone.
    const read=async frame=>{
      const [code]=await reader.readBarcodes(frame,{formats:["QRCode"],tryHarder:true,maxNumberOfSymbols:1});
      return code?.text;
    };
    const result=await read(pixels(source,width,height,1920));
    if (result || !active(request)) return result;
    const side=Math.min(1536,Math.round(Math.min(width,height)*0.8));
    if(side<240)return;
    // Centre crop avoids glare and background noise around ticket displays.
    const centre=pixels(source,width,height,side,true);
    return read(centre);
  }
  function updatePreview() {
    payment = parsePaymentQR(field("pay-input").value);
    field("payee").textContent = payment ? payment.name + (payment.name === payment.address ? "" : " · " + payment.address) : "";
    field("pay-amount").readOnly = payment?.amount != null;
    amountInput.value = payment?.amount ?? "";
    refreshLink();
    status(!payment ? "Enter a UPI ID or scan a payment QR." : !payment.amount ? "Enter the amount, then tap to open your payment app." : "Check the recipient before approving in your payment app.");
  }
  function acceptCode(code) {
    if (!code || field("capture").hidden) return false;
    const request=parsePaymentQR(code);
    if (!request) {
      status(code.startsWith("000201")
        ? "Can’t verify this merchant QR for UPI. Try a new code or scan directly in your payment app."
        : "This QR isn’t a supported UPI payment. Try the merchant’s UPI QR or enter their ID.");
      return false;
    }
    field("pay-input").value = code.startsWith("000201") ? "upi://pay?"+request.query : code;
    updatePreview();
    stopCamera();
    field("capture").hidden = true;
    if (payment.amount) {
      submitPayment();
    } else {
      if (payment.query.has("sign")) status("Enter the amount for your record and again in the payment app. The signed QR stays unchanged.");
      amountInput.focus();
    }
    return true;
  }
  field("pay-input").addEventListener("input",updatePreview);
  field("camera").onclick = async () => {
    stopCamera();
    field("camera").disabled=true;
    const request = scanRequest;
    status("Opening camera…");
    getDenseReader().catch(()=>{});
    try {
      const camera = await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:"environment"},width:{ideal:1920},height:{ideal:1080}},audio:false});
      if (request !== scanRequest || !dialog.open || document.hidden) { camera.getTracks().forEach(track => track.stop()); return; }
      stream = camera;
      if (!window.jsQR) await loadScript("./vendor/jsQR.js");
      if (request !== scanRequest) return;
      video.srcObject = stream;
      video.hidden = false;
      await video.play();
      if (request !== scanRequest) return;
      status("Centre the entire QR. For dense metro codes, move closer and avoid screen glare.");
      // Only one frame in flight. An old result cannot launch after closing,
      // backgrounding or switching to a different scan.
      async function scanFrame() {
        if (!active(request)) return;
        try {
          if (video.readyState>=2) {
            const code=await decode(video,video.videoWidth,video.videoHeight,request);
            if (active(request) && code) acceptCode(code);
          }
        } catch {
          if (active(request)) status("Move closer and centre the code. If needed, choose a QR photo.");
        }
        if (active(request)) timer=setTimeout(scanFrame,220);
      }
      scanFrame();
    } catch {
      if (request !== scanRequest) return;
      stopCamera();
      status("Camera unavailable. Check permission, choose a QR photo, or enter the UPI ID.");
    }
  };
  for(const input of [field("qr-file"),field("qr-camera")]) input.onchange = async () => {
    const file = input.files[0];
    input.value="";
    if (!file) return;
    stopCamera();
    const photoRequest = scanRequest;
    const imageURL = URL.createObjectURL(file);
    try {
      if (!window.jsQR) await loadScript("./vendor/jsQR.js");
      const image = new Image();
      image.src = imageURL;
      await image.decode();
      if (!active(photoRequest)) return;
      status("Reading QR on this device…");
      const code=await decode(image,image.naturalWidth,image.naturalHeight,photoRequest);
      if (!active(photoRequest)) return;
      if (code) acceptCode(code);
      else status("No readable QR found. Try a closer photo with all four corners visible.");
    } catch { if (active(photoRequest)) status("Could not read that photo. Try a clear QR image."); }
    finally { URL.revokeObjectURL(imageURL); }
  };
  function onHide() { if (document.hidden) stopCamera(); }
  document.addEventListener("visibilitychange",onHide);
  field("pay-close").onclick = () => dialog.close();
  dialog.onclose = () => {
    stopCamera();
    document.removeEventListener("visibilitychange",onHide);
    dialog.remove();
    if (pending) {
      if(state.tab==="orders")render();else navigate("orders");
      document.querySelector('[data-tx-id="'+pending.id+'"]')?.scrollIntoView({block:"center"});
    }
  };
  refreshLink();
  dialog.showModal();
}

function creditEditor(tx, mode) {
  const kinds = ["Salary", "Refund", "Other credit"];
  return `<form class="expense-editor" data-expense-mode="${mode}" data-expense-id="${esc(tx.id)}">
    <div class="expense-fields"><label>Credit type<select data-credit>${kinds.map(k => `<option ${k===tx.creditKind?"selected":""}>${k}</option>`).join("")}</select></label>
    <label>Received from<input data-merchant required value="${esc(tx.merchant)}"></label>
    <label>Date received<input data-date type="date" required value="${esc(tx.date)}"></label>
    <label>Amount received ₹<input data-amount type="number" min=".01" step=".01" required value="${esc(tx.draftAmount ?? (tx.amount||""))}"></label></div>
    <button class="primary">Save credit</button></form>`;
}

function openHousehold(root) {
  const key = "moneylens.household.v1";
  const person = name => ({name, income:0, sleep:56, work:0, care:0, study:0});
  let plan = {people:[person("Partner A"),person("Partner B")], costs:["Home and groceries","Help at home","Travel fund","Learning fund","Health and care"].map(name=>({name,amount:0})),
    duties:[{name:"Meals and groceries",owner:"Together"}], custom:false, percent:50, stage:"", review:"", agreement:""};
  try { const saved=localStorage.getItem(key); if(saved) plan=JSON.parse(saved); }
  catch { root.textContent="Could not open the saved household plan."; return; }
  function field(label,path,value,type="text",attrs="") {
    return `<label>${esc(label)}<input data-path="${path}" type="${type}" value="${esc(value)}" ${attrs}></label>`;
  }
  const moneyField=(label,path,value)=>field(label,path,value || "","number",'min="0" step=".01" inputmode="decimal" placeholder="0"');
  const remove=(kind,i)=>`<button class="secondary" type="button" data-remove="${kind}" data-index="${i}" aria-label="Remove ${kind==="costs"?"budget line":"responsibility"} ${i+1}">×</button>`;
  let undo;
  function draw() {
    const open=[...root.querySelectorAll("details[open]")].map(d=>d.dataset.person);
    root.innerHTML=`<h1 class="screen-title">Household plan</h1>
      <form class="expense-editor" id="householdForm">
      <div class="partners">${plan.people.map((p,i)=>`<section class="card partner">
        <h2><i class="dot"></i> Partner ${i?"B":"A"}</h2>
        <div class="plan-pair">${field("Name",`people.${i}.name`,p.name,"text","required")}
        ${moneyField("Take-home ₹ / month",`people.${i}.income`,p.income)}</div>
        <details data-person="${i}" ${open.includes(String(i))?"open":""}><summary>Time in a typical week</summary>
        <div class="plan-pair">${Object.entries({sleep:"Sleep",work:"Work and commute",care:"Home and care",study:"Protected learning"}).map(([k,label])=>field(label+" (h)",`people.${i}.${k}`,p[k],"number",'min="0" max="168" step=".5" required')).join("")}</div><p data-time="${i}"></p></details></section>`).join("")}</div>
      <aside class="card contributions"><h2>Contributions</h2>
        <label>Split<select data-path="custom"><option value="" ${!plan.custom?"selected":""}>Proportional to income</option>
          <option value="equal" ${plan.custom&&plan.equal?"selected":""}>Equal halves</option>
          <option value="custom" ${plan.custom&&!plan.equal?"selected":""}>Choose our own</option></select></label>
        <div data-custom>${field("Partner A’s share (%)","percent",plan.percent,"number",'min="0" max="100" step=".1" required')}</div>
        <div data-shares aria-live="polite"></div>
        <button class="primary">Save household plan</button><p role="status" data-status>Changes save on this device.</p>
      </aside>
      <section class="card plan-list"><div class="flex-title"><h2>Shared monthly budget</h2><strong data-budget></strong></div>
        ${plan.costs.map((c,i)=>`<div class="plan-row">${field("Expense or goal",`costs.${i}.name`,c.name)}${moneyField("Amount ₹",`costs.${i}.amount`,c.amount)}${remove("costs",i)}</div>`).join("")}
        <button type="button" class="secondary" data-add="costs">+ Add budget line</button>
        ${undo?.kind==="costs"?'<button type="button" class="secondary" data-undo>Undo removal</button>':""}</section>
      <section class="card plan-list"><h2>Responsibilities</h2>
        ${plan.duties.map((d,i)=>`<div class="plan-row duty">${field("Task",`duties.${i}.name`,d.name)}
          <label>Who plans it<select data-path="duties.${i}.owner">${["Together","A","B","Discuss together"].map(v=>`<option value="${v}" ${v===d.owner?"selected":""}>${v}</option>`).join("")}</select></label>${remove("duties",i)}</div>`).join("")}
        <button type="button" class="secondary" data-add="duties">+ Add responsibility</button>
        ${undo?.kind==="duties"?'<button type="button" class="secondary" data-undo>Undo removal</button>':""}</section>
      <section class="card plan-list"><h2>Next check-in</h2>${field("Life stage or upcoming change","stage",plan.stage)}${field("Support, rotation or changes to discuss","agreement",plan.agreement)}${field("Revisit together","review",plan.review,"date")}</section>
    </form>`;
    refresh();
  }
  function refresh() {
    const total=plan.costs.reduce((n,c)=>n+Math.round(c.amount*100),0);
    const [a,b]=plan.people, income=a.income+b.income;
    const ratio=plan.custom?plan.percent/100:income?a.income/income:0;
    const first=Math.round(total*ratio);
    root.querySelector("[data-custom]").hidden=!plan.custom||plan.equal;
    root.querySelector('[data-path="percent"]').disabled=!plan.custom||plan.equal;
    root.querySelectorAll('select[data-path$=".owner"]').forEach(select=>{
      select.options[1].textContent=a.name||"Partner A";
      select.options[2].textContent=b.name||"Partner B";
    });
    root.querySelector("[data-budget]").textContent=fmt(total/100);
    root.querySelector("[data-shares]").innerHTML=`<span class="eyebrow">Monthly budget</span>
      <strong class="plan-total">${fmt(total/100)}</strong><small>${fmt(total*12/100)} per year</small>`+
      (income||plan.custom ? `<div class="share-track"><div style="width:${Math.max(0,Math.min(100,ratio*100))}%"></div></div>`+
        plan.people.map((p,i)=>{
          const share=(i?total-first:first)/100,left=Math.round((p.income-share)*100)/100;
          return `<div class="person-share"><div class="flex-title"><strong><i class="dot"></i> ${esc(p.name)} · ${Number(((i?1-ratio:ratio)*100).toFixed(1))}%</strong><strong>${fmt(share)}</strong></div>
            <small class="${left<0?"shortfall":""}">${left<0?fmt(-left)+" short · adjust the split or budget":fmt(left)+" left for personal use"}</small></div>`;
        }).join("") : "<p>Enter take-home pay for an income-based split, or choose a split above.</p>");
    plan.people.forEach((p,i)=>{const free=168-p.sleep-p.work-p.care-p.study;root.querySelector('[data-time="'+i+'"]').textContent=free>=0?free+" unallocated hours per week":"Estimates exceed a week by "+(-free)+" hours.";});
  }
  function save() {
    const status=root.querySelector("[data-status]");
    if(!root.querySelector("form").checkValidity()){status.textContent="Check the highlighted fields before saving.";return;}
    try {localStorage.setItem(key,JSON.stringify(plan));status.textContent="Household plan saved.";}
    catch {status.textContent="Could not save. Your edits are still here.";}
  }
  draw();
  root.oninput=e=>{
    const el=e.target;if(!el.dataset.path)return;
    const parts=el.dataset.path.split("."), prop=parts.pop(), target=parts.reduce((o,k)=>o[k],plan);
    if(prop==="custom"){
      plan.custom=!!el.value;plan.equal=el.value==="equal";
      if(plan.equal){plan.percent=50;root.querySelector('[data-path="percent"]').value=50;}
    }else target[prop]=el.type==="number"?Number(el.value):el.value;
    refresh();save();
  };
  root.onclick=e=>{
    const {add,remove,index}=e.target.dataset;
    if(add)plan[add].push(add==="costs"?{name:"",amount:0}:{name:"",owner:"Together"});
    else if(remove)undo={kind:remove,index,item:plan[remove].splice(Number(index),1)[0]};
    else if(e.target.hasAttribute("data-undo")&&undo){plan[undo.kind].splice(Number(undo.index),0,undo.item);undo=null;}
    else return;
    draw();save();
    if(add)root.querySelector(`[data-path="${add}.${plan[add].length-1}.name"]`).focus();
  };
  root.onsubmit=e=>{e.preventDefault();save();};
}

function dashboardRows() {
  return spendingRows().filter(tx => tx.date?.startsWith(state.dashboardMonth));
}

function dashboardMonthDate() {
  const [year, month] = state.dashboardMonth.split("-").map(Number);
  return new Date(year, month - 1, 1);
}

function dashboard() {
  const rows = dashboardRows();
  const total      = rows.reduce((s, tx) => s + tx.amount, 0);
  const categories = totalsByCategory(rows);
  const merchants  = totalsByMerchant(rows);
  const maxM       = Math.max(...merchants.map(m => m.value), 1);
  const ordersCount = rows.length;
  const recent = state.transactions.filter(tx => tx.date?.startsWith(state.dashboardMonth))
    .sort((a,b) => (b.date || "").localeCompare(a.date || "")).slice(0,3);

  return `
    <header class="native-page-heading"><h1 class="screen-title">Home</h1><div class="actions">
      <button class="primary" data-scan-pay>Scan and Pay</button>
      <button class="secondary" data-tab="household">Household plan</button>
      <button class="secondary home-market" data-tab="market">Market Pulse <span aria-hidden="true">↗</span></button>
    </div></header>
    ${window.MoneyLensSchool.invitation()}
    <section class="card dashboard-spending">
    <div class="spending-heading"><div class="eyebrow">Recorded spending</div><div class="month-switch">
      <button class="secondary" data-month-step="-1" aria-label="Previous month">‹</button>
      <button class="secondary" data-month-step="0" aria-label="Return to this month">${dashboardMonthDate().toLocaleDateString("en-IN",{month:"long",year:"numeric"})}</button>
      <button class="secondary" data-month-step="1" aria-label="Next month">›</button>
    </div></div>
      <div class="hero-row"><div class="total">${fmt(total)}</div></div>
      <div class="metrics">
        <div class="metric"><strong>${ordersCount}</strong><span>Expenses</span></div>
        <div class="metric"><strong>${new Set(rows.map(tx => tx.merchant)).size}</strong><span>Merchants</span></div>
        <div class="metric"><strong>${rows.filter(tx => tx.items?.length).length}</strong><span>With items</span></div>
      </div>
    </section>
    <div class="dashboard-grid">
    <section class="card">
      <div class="section-label">By category</div>
      ${categories.length ? `<div class="category-grid">
        ${renderDonut(categories, total)}
        <div>
          ${categories.slice(0, 5).map(cat => `
            <div class="legend-row">
              <div class="legend-left">
                <span style="font-size:13px">${esc(cat.emoji)}</span>
                <span>${esc(cat.name)}</span>
              </div>
              <div class="amount">${fmt(cat.value)}</div>
            </div>`).join("")}
        </div>
      </div>` : '<p class="page-subtitle">Add a purchase to see where your money went this month.</p><button class="secondary dashboard-add" data-tab="import">Add a transaction</button>'}
    </section>
    ${merchants.length ? `<section class="card">
      <div class="section-label">Top merchants</div>
      ${merchants.map(m => `
        <div class="merchant-bar">
          <div class="bar-head"><span>${esc(m.name)}</span><strong>${fmt(m.value)}</strong></div>
          <div class="bar-track"><div class="bar-fill" style="width:${(m.value / maxM) * 100}%;background:${m.color}"></div></div>
        </div>`).join("")}
    </section>` : ""}
    <section class="card">
      <div class="section-label">Recent transactions</div>
      ${recent.map(tx => transactionRow(tx)).join("") || '<p class="page-subtitle">No transactions this month.</p>'}
    </section>
    </div>`;
}

// ─── Orders screen ────────────────────────────────────────────────────────────
function expenseMatches(tx, filters={}){
 const {search="",category="",from="",to=""}=filters;
 if(filters.review&&!needsCategory(tx))return false;
 if(category&&tx.category!==category&&!(tx.items||[]).some(i=>i.category===category))return false;
 if((from||to)&&! /^\d{4}-\d{2}-\d{2}$/.test(tx.date||""))return false;
 if(from&&tx.date<from||to&&tx.date>to)return false;
 const hay=[tx.creditKind, tx.liteTopUp ? 'UPI Lite top-up' : tx.liteFundingID ? 'Paid from UPI Lite' : '',tx.merchant,tx.merchantRef,tx.category,categoryMeta(tx.category).name,tx.subcategory,tx.receipt?.invoiceNumber,...(tx.items||[]).flatMap(i=>[i.name,i.productAlias,i.category,categoryMeta(i.category).name,i.subcategory])].join(" ").toLowerCase();
 return search.toLowerCase().trim().split(/\s+/).every(t=>hay.includes(t));
}
function waitingLabel(parts){
  const n=new Set(parts.map(p=>p.group)).size;
  return n+" waiting order"+(n===1?"":"s");
}

function amazonButton(){
  return `<button type="button" class="zepto-open amazon-open" data-amazon>
    <svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round"><path d="m3 7 9-5 9 5v10l-9 5-9-5zM3 7l9 5 9-5m-9 5v10M7.5 4.5l9 5v4"/></svg>
    <span>Amazon invoices<small>${pendingAmazon.length?pendingAmazon.length+" waiting":"Group orders by payment"}</small></span>
    <span aria-hidden="true">${pendingAmazon.length?"Open ›":"＋"}</span>
  </button>`;
}

function showAmazon(){
  const amazon=MoneyLensAmazon,original=state.transactions,parts=[...pendingAmazon];
  const dialog=document.createElement("dialog");
  dialog.className="zepto-sheet amazon-sheet";
  dialog.innerHTML=`<header><h2>Amazon invoices</h2><button class="secondary" data-close>Close</button></header>
    <p>Select all the Amazon India order PDFs for one or more charges. We match exact totals on this device. Your bank amount stays unchanged.</p>
    <label class="file-button secondary">＋ Choose PDFs<input type="file" multiple accept="application/pdf,.pdf" aria-label="Choose Amazon invoices"></label>
    <p class="z-report" role="status"></p><div class="a-groups"></div><div class="z-orders"></div>
    <footer><p data-count role="status"></p>
      <label class="z-next"><input type="checkbox" data-next>Open bank messages after saving</label>
      <button class="primary" data-save hidden>Save</button>
      <button class="secondary" data-bank-next>Import bank messages</button></footer>`;
  const q=s=>dialog.querySelector(s),report=q(".z-report"),list=q(".z-orders"),save=q("[data-save]"),
    bank=q("[data-bank-next]"),next=q("[data-next]"),input=q("input");
  let orders=[],selects=[],worker,busy=false;
  const choices=()=>selects.map(el=>el.value);
  function update(){
    const {groups,pending,balanced}=amazon.selection(orders,choices());
    q(".a-groups").innerHTML=[...groups.values()].map(({tx,parts,total})=>`<div class="a-sum">
      <span>${parts.length} order${parts.length===1?"":"s"} · ${esc(tx.date)}<small>${esc(tx.merchant)} · …${esc(tx.id.slice(-4))}</small></span>
      <strong>${fmt(total/100)}<small>${total===Math.round(tx.amount*100)?"✓ Exact match":"Payment "+fmt(tx.amount)}</small></strong></div>`).join("");
    q("[data-count]").textContent=balanced?groups.size+(groups.size===1?" payment":" payments")+" · "+pending.length+" waiting · No new debits":"Each group must add up to the payment. Leave other orders waiting.";
    save.hidden=!orders.length&&!pendingAmazon.length;
    next.parentElement.hidden=save.hidden;
    bank.hidden=!save.hidden;
    save.disabled=!balanced||busy;
    save.textContent=next.checked?"Save & open bank messages":groups.size?"Save matches":pending.length?"Save for later":"Save changes";
  }
  function preview(failures=0){
    const previous=new Map(orders.map((o,i)=>[o.part.id,{choice:selects[i].value,auto:o.target}]));
    const plan=amazon.plan(original,parts);
    orders=plan.orders;
    report.textContent=[orders.length?orders.length+(orders.length===1?" order read":" orders read"):"",plan.duplicates?plan.duplicates+" already included":"",
      failures?failures+" unreadable. Use an Amazon India order summary or supported text invoice up to 12 MB. Connect once to load the image reader.":""].filter(Boolean).join(" · ");
    list.innerHTML=orders.map(({part,candidates,target},index)=>`<article>
      <header><div><small>${esc(part.date)}</small><h3>Order …${esc(part.id.slice(-5))}</h3></div><b>${fmt(part.total/100)}</b></header>
      <details class="basket"><summary>${part.items.length} item lines · ${fmt(part.fees/100)} fees</summary>
      ${part.items.map(i=>`<div class="basket-line"><span>${esc(i.name)}<small>${i.quantity} × ${fmt(i.cost/i.quantity/100)}</small></span><b>${fmt(i.cost/100)}</b></div>`).join("")}
      ${part.discount?`<p>Includes ${fmt(part.discount/100)} off</p>`:""}</details>
      <label>Payment in History<select aria-label="Payment for Amazon order ${index+1}">
      <option value="">Keep waiting</option>
      ${candidates.map(t=>`<option value="${esc(t.id)}" ${t.id===target?"selected":""}>${fmt(t.amount)} · ${esc(t.date)} · ${esc(t.merchant)} · …${esc(t.id.slice(-4))}</option>`).join("")}
      <option value="skip">Remove from list</option></select></label>
      ${candidates.length?"":'<p class="z-match">Waiting for an Amazon debit without items or a split.</p>'}</article>`).join("");
    selects=[...list.querySelectorAll("select")];
    orders.forEach((o,i)=>{
      const old=previous.get(o.part.id);
      if(old && old.auto===o.target && old.choice!==(old.auto||""))selects[i].value=old.choice;
    });
    update();
  }
  next.onchange=list.onchange=update;
  input.onchange=async()=>{
    const files=[...input.files];input.value="";
    if(!files.length)return;
    busy=input.disabled=save.disabled=bank.disabled=next.disabled=list.inert=true;
    let failures=0;
    try{
      for(const [i,file] of files.entries()){
        if(!dialog.open)return;
        report.textContent="Reading privately · "+(i+1)+" of "+files.length;
        try{
          parts.push(await amazon.read(file,async()=>worker??=await amazon.createReader()));
        }catch{failures++;}
      }
    }finally{
      worker?.terminate();worker=null;
      busy=input.disabled=bank.disabled=next.disabled=list.inert=false;
      if(dialog.open)preview(failures);
    }
  };
  save.onclick=()=>{
    if(busy||save.disabled)return;
    if(original!==state.transactions){report.textContent="History changed. Reopen invoices.";return;}
    try{
      const result=amazon.apply(original,orders,choices(),inferCategoryWithConfidence);
      persistBrowserTransactions(result.transactions,pendingZepto,result.pending);
      state.tab="orders";render();window.scrollTo(0,0);
      document.querySelector("#orders .page-subtitle").textContent=result.matched+" payments updated · "+result.pending.length+" Amazon orders waiting.";
    }catch(error){q("[data-count]").textContent=error.message;return;}
    dialog.close();
    if(next.checked)showBankImport(true);
  };
  bank.onclick=()=>{dialog.close();showBankImport(true);};
  q("[data-close]").onclick=()=>dialog.close();
  dialog.onclose=()=>dialog.remove();
  document.body.append(dialog);preview();dialog.showModal();
}

function zeptoButton(){
  return `<button type="button" class="zepto-open" data-zepto>
    <svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M5 21V3l3 2 4-2 4 2 3-2v18l-3-2-4 2-4-2zM9 9h6M9 13h3m3 0h.1"/></svg>
    <span>Zepto invoices<small>${pendingZepto.length?waitingLabel(pendingZepto):"Match PDFs to bank payments"}</small></span>
    <span aria-hidden="true">${pendingZepto.length?"Open ›":"＋"}</span>
  </button>`;
}

function showZepto(){
  const original=state.transactions;
  const dialog=document.createElement("dialog");
  dialog.className="zepto-sheet";
  dialog.innerHTML=`<header><h2>Zepto invoices</h2><button class="secondary" data-close>Close</button></header>
    <p>Choose all parts of each order together. We match your payments on this device. Unmatched orders wait for more PDFs or bank messages.</p>
    <label class="file-button secondary">＋ Choose PDFs<input type="file" multiple accept="application/pdf,.pdf" aria-label="Choose Zepto invoices"></label>
    <p class="z-report" role="status"></p>
    <div class="z-batch" hidden><b>Possible partial orders</b><p></p>
      <button type="button" class="secondary">Select same-day payments</button></div>
    <div class="z-orders"></div>
    <footer><p data-count role="status"></p>
      <label class="z-next"><input type="checkbox" data-next>Open bank messages after saving</label>
      <button class="primary" data-save hidden>Save</button>
      <button class="secondary" data-bank-next>Import bank messages</button></footer>`;
  const q=selector=>dialog.querySelector(selector);
  const report=q(".z-report"),list=q(".z-orders"),save=q("[data-save]"),input=q("input"),bank=q("[data-bank-next]");
  const next=q("[data-next]");
  const files=[...pendingZepto],failed=[];
  let groups=[],selects=[],duplicates=0;
  const batch=q(".z-batch");
  next.onchange=update;
  function update(){
    const used=new Set();
    let conflict=false,waiting=0,skipped=0;
    selects.forEach((el,i)=>{
      const g=groups[i],match=g.candidates.find(c=>c.tx.id===el.value);
      const feedback=el.closest("article").querySelector(".z-match");
      feedback.classList.toggle("exact",!!match && g.target===el.value);
      if(match){
        if(used.has(el.value))conflict=true;
        used.add(el.value);
        feedback.textContent=(g.target===el.value?"Auto-matched":"Selected")+
          (match.diff?" · Payment "+fmt(Math.abs(match.diff)/100)+(match.diff>0?" higher":" lower"):" · Exact amount")+
          (match.tx.date!==g.date?" · Different date":"");
      }else if(el.value==="skip"){
        skipped++;
        feedback.textContent="Remove these PDFs from the waiting list. History stays unchanged.";
      }else{
        waiting++;
        const suggested=g.suggestion;
        feedback.textContent=suggested?
          "Same-day payment "+fmt(suggested.tx.amount)+" is "+fmt(Math.abs(suggested.diff)/100)+(suggested.diff>0?" higher. Add missing PDFs":" lower. Check discounts")+" or choose that payment if correct.":
          g.candidates.length?"No unique match selected. Only choose a payment if you recognise it.":
          "No available Zepto payment. Existing items and splits stay protected.";
      }
    });
    q("[data-count]").textContent=conflict?"One payment cannot be used twice.":groups.length?
      used.size+" to match · "+waiting+" waiting"+(skipped?" · "+skipped+" removed":"")+" · No new debits":"";
    const partial=groups.filter((g,i)=>!selects[i].value && g.suggestion?.diff>0 &&
      g.suggestion.tx.bankFingerprint && !used.has(g.suggestion.tx.id));
    batch.hidden=!partial.length;
    batch.querySelector("p").textContent=partial.map(g=>g.date+" · "+fmt(g.total/100)+" of "+fmt(g.suggestion.tx.amount)).join("\n")+
      "\nOnly select these together if the payments are correct. The difference stays unitemised.";
    batch.querySelector("button").onclick=()=>{
      for(const g of partial)selects[groups.indexOf(g)].value=g.suggestion.tx.id;
      update();
    };
    save.disabled=bank.disabled=conflict;
    save.hidden=!groups.length && !pendingZepto.length;
    next.parentElement.hidden=!groups.length;
    bank.hidden=!!groups.length;
    save.textContent=next.checked?"Save & open bank messages":used.size?"Save matches"+(waiting?" & keep rest waiting":""):skipped?"Save changes":"Save for later";
  }
  function preview(){
    const previous=new Map(groups.map((g,i)=>[g.key,{total:g.total,value:selects[i].value,auto:g.target}]));
    const plan=MoneyLensZepto.plan(original,files);
    groups=plan.groups;
    duplicates=plan.duplicates;
    report.textContent=[groups.length?groups.length+" order"+(groups.length===1?"":"s"):"",duplicates?duplicates+" already included":"",...failed].filter(Boolean).join(" · ");
    list.innerHTML=groups.map((g,index)=>{
      const count=g.lines.length;
      return `<article><header><div><small>${esc(g.date)} · ${g.batch.length} PDF${g.batch.length===1?"":"s"}</small>
        <h3>Order …${esc(g.key.split("|").pop().slice(-6))}</h3></div><b>${fmt(g.total/100)}</b></header>
        <div class="z-sub">${fmt(g.subtotal/100)} in items + ${fmt(g.fees/100)} fees${g.existing?" · Includes previous PDFs":""}</div>
        <details class="basket"><summary>${count} new item${count===1?"":"s"}</summary>
          ${g.lines.map(t=>`<div class="basket-line"><span>${esc(t.name)}<small>${t.quantity} × ${fmt(t.price/t.quantity)}</small></span><b>${fmt(t.price)}</b></div>`).join("")}
        </details>
        <label>Payment in History<select aria-label="Payment for order ${index+1}">
          <option value="">Keep waiting for a payment</option>
          ${g.candidates.map(c=>`<option value="${esc(c.tx.id)}" ${g.target===c.tx.id?"selected":""}>${fmt(c.tx.amount)} · ${esc(c.tx.date)} · ${esc(c.tx.merchant)} · …${esc(c.tx.id.slice(-4))}</option>`).join("")}
          <option value="skip">Remove from list</option>
        </select></label><p class="z-match"></p></article>`;
    }).join("");
    selects=[...list.querySelectorAll("select")];
    selects.forEach((el,i)=>{
      const g=groups[i],old=previous.get(g.key);
      if(old && old.total===g.total && old.auto===g.target && [...el.options].some(o=>o.value===old.value))el.value=old.value;
    });
    list.onchange=update;
    update();
  }
  input.onchange=async()=>{
    const chosen=[...input.files];
    if(!chosen.length)return;
    input.value="";
    failed.length=0;
    save.disabled=bank.disabled=next.disabled=input.disabled=true;
    batch.inert=list.inert=true;
    for(const [i,file] of chosen.entries()){
      if(!dialog.open)return;
      report.textContent="Reading on device · "+(i+1)+" of "+chosen.length;
      try{
        files.push(await MoneyLensZepto.read(file));
      }catch{
        failed.push(file.name+" couldn’t be read. Choose a text-based Zepto invoice (up to 12 MB).");
      }
    }
    if(!dialog.open)return;
    batch.inert=list.inert=next.disabled=input.disabled=false;
    preview();
  };
  function commit(openBank){
    if(original!==state.transactions){report.textContent="History changed. Reopen invoices to review.";return;}
    if(groups.length || pendingZepto.length)try{
      const result=MoneyLensZepto.apply(original,groups,selects.map(s=>s.value),inferCategoryWithConfidence);
      persistBrowserTransactions(result.transactions,result.pending);
      state.tab="orders";
      render();
      const heading=document.querySelector("#orders .page-subtitle");
      heading.textContent=result.matched+" matched · "+waitingLabel(result.pending)+" · No new debits.";
      window.scrollTo(0,0);
    }catch(error){report.textContent=error.message;return;}
    dialog.close();
    if(openBank)showBankImport(true);
  }
  save.onclick=()=>commit(next.checked);
  bank.onclick=()=>commit(true);
  q("[data-close]").onclick=()=>dialog.close();
  dialog.onclose=()=>dialog.remove();
  document.body.append(dialog);
  preview();
  dialog.showModal();
}

function showBankImport(openPaste=false) {
  const dialog=document.createElement("dialog");
  dialog.className="bank-sheet";
  dialog.innerHTML='<div class="flex-title"><h2>Import bank alerts</h2><button class="secondary" data-close>Close</button></div>'+
    '<details class="sms-paste"><summary>Paste bank messages</summary><textarea aria-label="Bank messages" autocomplete="off" spellcheck="false" placeholder="Paste one or more ICICI Bank alerts"></textarea><button type="button" class="primary" data-read>Review messages</button></details>'+
    '<p>ICICI alerts or encrypted transfers stay on this device. Save once to match waiting Amazon and Zepto invoices. Only confirmed payments are imported.</p>'+
    '<label class="secondary file-button">Choose .rtf or .txt file<input type="file" accept=".txt,.rtf,text/plain,text/rtf,application/rtf"></label>'+
    '<form hidden class="unlock-transfer"><label>Transfer passphrase<input type="password" autocomplete="off" required></label><button class="secondary">Unlock</button></form>'+
    '<p role="status"></p><div class="bank-list"></div><button class="primary" data-add hidden></button>';
  document.body.append(dialog);
  const input=dialog.querySelector("input"), add=dialog.querySelector("[data-add]");
  const info=dialog.querySelector("[role=status]"),list=dialog.querySelector(".bank-list");
  dialog.querySelector("[data-close]").onclick=()=>dialog.close();
  dialog.onclose=()=>dialog.remove();
  dialog.showModal();
  const unlock=dialog.querySelector("form"), password=unlock.querySelector("input");
  const paste=dialog.querySelector(".sms-paste"), sms=paste.querySelector("textarea"), read=paste.querySelector("button");
  if(openPaste===true){paste.open=true;sms.focus();}
  let encrypted;
  function startReading(){
    input.disabled=true;
    read.disabled=true;
    add.hidden=true;
    list.replaceChildren();
    unlock.hidden=true;
    encrypted=null;
    password.value="";
    info.textContent="Reading on device…";
  }
  read.onclick=async()=>{
    startReading();
    try{
      const result=await MoneyLensBank.read(sms.value);
      preview(result);
      paste.open=false;
      sms.value="";
    }catch(error){info.textContent=error.message;}
    finally{input.disabled=false;read.disabled=false;}
  };
  unlock.onsubmit=async event=>{
    event.preventDefault();
    if(!encrypted||input.disabled)return;
    input.disabled=read.disabled=true;
    info.textContent="Unlocking on device…";
    try{
      const bytes=Uint8Array.from(atob(encrypted),c=>c.charCodeAt(0));
      const {data}=await openBackup(bytes,password.value);
      const rows=JSON.parse(data.transactions);
      if(!Array.isArray(rows)||rows.some(t=>!t.bankFingerprint||t.source!=="paymentNotification"||t.liteFundingID||t.liteTopUp||t.upiPending||!Array.isArray(t.items)||t.items.some(i=>!syncUUID(i.id)||!validMoney(i.price)||i.price<=0||!(i.quantity>0)||typeof i.category!=="string")))throw Error();
      if(!dialog.open)return;
      preview({rows,repeated:0});
      unlock.hidden=true;
      encrypted=null;
    }catch{info.textContent="Check your passphrase and transfer file. Nothing was added.";}
    finally{password.value="";input.disabled=read.disabled=false;}
  };
  input.onchange=async()=>{
    const file=input.files[0];
    if(!file)return;
    startReading();
    paste.open=false;
    sms.value="";
    try {
      if(file.size>2_000_000)throw Error("Choose a file under 2 MB.");
      const text=await file.text();
      if(text.startsWith("MoneyLens-Alerts-1\n")){
        encrypted=text.slice(text.indexOf("\n")+1).trim();
        unlock.hidden=false;
        info.textContent="Enter the passphrase to review this transfer.";
        return;
      }
      preview(await MoneyLensBank.read(text));
    } catch(error){info.textContent=error.message;}
    finally{input.disabled=read.disabled=false;input.value="";}
  };
  function preview({rows,repeated,acknowledgements=0}){
      if(!dialog.open)return;
      if(!rows.length && acknowledgements){info.textContent="Card bill acknowledgements skipped. No new payment or income.";return;}
      if(!rows.length)throw Error("No supported confirmed transactions found. Check that the file contains ICICI Bank alerts.");
      const original=state.transactions;
      const review=MoneyLensBank.review(rows,original).filter(m=>!m.known);
      const lite=rows.filter(t=>t.liteSummaryCount),credits=rows.filter(t=>t.creditKind).length;
      const possible=review.filter(m=>m.possible).length;
      info.textContent=[(rows.length-credits-lite.length)+" debits",credits+" credits",
        lite.length?lite.length+" Lite totals ("+lite.reduce((s,t)=>s+t.liteSummaryCount,0)+" purchases)":null,
        acknowledgements?acknowledgements+" card bill acknowledgement(s) skipped":null,
        repeated?repeated+" repeated in file":null,rows.length-review.length?(rows.length-review.length)+" already imported":null].filter(Boolean).join(" · ")+
        (possible?". "+possible+" possible matches left unchecked. Compare with History before adding.":"")+
        (review.length&&lite.length?" Lite totals count toward spending only. Linked purchases reduce the daily total.":"");
      if(!review.length){
        if(pendingZepto.length){
          add.hidden=add.disabled=false;
          add.textContent="Match waiting invoices";
          add.onclick=()=>{dialog.close();showZepto();};
        }
        return;
      }
      review.sort((a,b)=>Number(!!b.possible)-Number(!!a.possible)||b.row.date.localeCompare(a.row.date));
      list.innerHTML=review.map(({row,possible,attach},index)=>{
        if(!row.items.length)Object.assign(row,row.creditKind||row.liteSummaryCount?{category:"Other"}:merchantDefaults(row.merchant));
        const line=row.cardRepayment?"Card repayment · excluded from spending":row.creditKind||(row.liteSummaryCount?"Lite · "+row.liteSummaryCount+" payments":row.category==="Other"?"Uncategorised":row.subcategory||categoryMeta(row.category).name);
        const mergeable=possible && row.items.length && !possible.items?.length && canRelabel(possible) && !possible.split;
        return `<div class="import-entry"><label><input type="checkbox" ${possible?"":"checked"}>
          <span>${esc(row.merchant)}<small>${esc(row.date+" · "+line)}</small>
          ${attach?'<small class="inflow">Add items to existing debit</small>':""}
          ${possible?'<small class="bank-match">In History · '+esc(possible.merchant)+'</small>':""}
          </span><strong class="${row.creditKind?"inflow":""}">${row.creditKind?"+":row.liteSummaryCount?"":"−"}${fmt(row.amount)}</strong></label>
          ${mergeable?'<select data-merge="'+index+'" aria-label="How to handle possible match"><option value="link">Attach items to matching payment</option><option value="new">Separate purchase</option></select>':""}
          ${basketSummary(row)}</div>`;
      }).join("");
      const checks=[...list.querySelectorAll("input")];
      const selection=()=>review.filter((_,i)=>checks[i].checked);
      list.onchange=()=>{
        const n=selection().length;
        add.textContent="Save selected ("+n+")";
        add.disabled=!n;
      };
      list.onchange();
      add.hidden=false;
      add.onclick=()=>{
        const chosen=selection();
        if(!chosen.length)return;
        if(original!==state.transactions){info.textContent="History changed. Review again.";return;}
        const changes=new Map(),fresh=[];
        for(const entry of chosen){
          const {row,attach,possible}=entry;
          const decision=list.querySelector('[data-merge="'+review.indexOf(entry)+'"]');
          const target=attach||(decision?.value==="link"&&possible);
          if(target){
            changes.set(target.id,{...target,bankFingerprint:row.bankFingerprint,bankChannel:row.bankChannel,
              items:row.items,receipt:row.receipt,zeptoOrder:row.zeptoOrder,category:target.categoryConfirmed?target.category:row.category});
          }else fresh.push(row);
        }
        let linked=0,amazonLinked=0;
        try {
          let next=[...fresh,...original.map(t=>changes.get(t.id)||t)],zeps=pendingZepto,amz=pendingAmazon;
          if(zeps.length){
            const {groups}=MoneyLensZepto.plan(next,zeps);
            const result=MoneyLensZepto.apply(next,groups,groups.map(g=>g.target),inferCategoryWithConfidence);
            next=result.transactions;zeps=result.pending;linked=result.matched;
          }
          if(amz.length){
            const {orders}=MoneyLensAmazon.plan(next,amz);
            const result=MoneyLensAmazon.apply(next,orders,orders.map(o=>o.target),inferCategoryWithConfidence);
            next=result.transactions;amz=result.pending;amazonLinked=result.matched;
          }
          persistBrowserTransactions(next,zeps,amz);
        }
        catch(error){info.textContent=error.message;return;}
        dialog.close();
        state.tab="orders";
        render();
        window.scrollTo(0,0);
        document.querySelector("#orders .page-subtitle").textContent=fresh.length+" added · "+changes.size+" updated."+(linked?" Matched "+linked+" Zepto orders.":"");
        if(amazonLinked)document.querySelector("#orders .page-subtitle").textContent+=" Matched "+amazonLinked+" Amazon payment(s).";
        if(pendingZepto.length)document.querySelector("#orders .page-subtitle").textContent+=" "+waitingLabel(pendingZepto)+" in Zepto invoices.";
      };
  }
}

// Allocate integer paise by largest remainder, with stable tie breaking.
function apportion(total,weights){
  const sum=weights.reduce((s,v)=>s+v,0);
  if(!Number.isSafeInteger(total)||total<0||!Number.isFinite(sum)||sum<=0||weights.some(w=>w<0))throw Error("Check the amounts to split.");
  const parts=weights.map((w,i)=>{const exact=total*w/sum;return {i,value:Math.floor(exact),fraction:exact%1};});
  const left=total-parts.reduce((s,v)=>s+v.value,0);
  [...parts].sort((a,b)=>b.fraction-a.fraction).slice(0,left).forEach(v=>v.value++);
  return parts.map(v=>v.value);
}

function splitShares(tx,plan){
  const n=plan.people.length, paid=Math.round(tx.amount*100);
  if(n<2||n>8||!Number.isSafeInteger(paid)||paid<=0)throw Error("Check the bill and participants.");
  if(plan.mode==="equal")return apportion(paid,Array(n).fill(1));
  if(plan.mode==="percent"){
    const percentages=plan.people.map(p=>validMoney(p.percent)?Math.round(p.percent*100):NaN);
    if(percentages.some(x=>!Number.isInteger(x)||x<0)||percentages.reduce((a,b)=>a+b,0)!==10000)throw Error("Percentages must add up to 100%.");
    return apportion(paid,percentages);
  }
  if(plan.mode!=="items"||!tx.items?.length||plan.lines.length!==tx.items.length)throw Error("Add the items to this purchase first.");
  const prices=plan.lines.map(line=>Math.round(line.price*100));
  if(prices.some(v=>!Number.isSafeInteger(v)||v<=0))throw Error("Enter each item's original line price.");
  const fixed=plan.lines.reduce((s,line,i)=>s+(line.full?prices[i]:0),0);
  if(fixed>paid)throw Error("Full-price items exceed the bill.");
  const pool=prices.map((price,i)=>plan.lines[i].full?0:price);
  if(!pool.some(Boolean)&&fixed!==paid)throw Error("Choose at least one item to share the difference.");
  const allocated=pool.some(Boolean)?apportion(paid-fixed,pool):pool;
  const totals=Array(n).fill(0);
  plan.lines.forEach((line,i)=>{
    if(!Number.isInteger(line.owner)||line.owner< -1||line.owner>=n)throw Error("Choose an owner for each item.");
    const cents=line.full?prices[i]:allocated[i];
    if(line.owner===-1)totals.forEach((_,j)=>totals[j]+=cents/n);
    else totals[line.owner]+=cents;
  });
  return apportion(paid,totals);
}

function splitBalance(tx){
  const shares=splitShares(tx,tx.split);
  const due=shares.reduce((total,v,i)=>total+(i&&!tx.split.people[i].settled?v:0),0);
  return {mine:shares[0]/100,due:due/100,shares};
}

function repeatExpense(tx,now=new Date()){
  if(!canRelabel(tx))throw Error("Choose a completed purchase.");
  const time=[now.getHours(),now.getMinutes()].map(n=>String(n).padStart(2,"0")).join(":");
  const items=(tx.items||[]).map(({name,quantity,price,category,subcategory,productAlias})=>
    ({id:uid(),name,quantity,price,category,subcategory,productAlias}));
  return {id:uid(),merchant:tx.merchant,amount:tx.amount,date:localDate(now),time,
    category:tx.category,subcategory:tx.subcategory,categoryConfirmed:true,items,
    source:"manual",repeated:true};
}

function purchaseTools(tx){
  if(!canRelabel(tx))return "";
  const balance=tx.split?splitBalance(tx):null;
  return `<div class="purchase-tools">${basketSummary(tx)}
    <button class="split-button log-again" data-log-again="${esc(tx.id)}" aria-label="Log again · ${esc(tx.merchant)}">↻ Log again</button>
    <button class="split-button" data-split="${esc(tx.id)}"><span aria-hidden="true">◫</span> ${balance?balance.due?fmt(balance.due)+" owed to you":"Settled":"Split bill"}</button>
  </div>`;
}

function splitOverview(){
  const bills=state.transactions.filter(t=>t.split&&canRelabel(t));
  if(!bills.length)return "";
  let outstanding=0;
  const entries=bills.map(tx=>{
    const {mine,due,shares}=splitBalance(tx);
    outstanding+=Math.round(due*100);
    const owed=tx.split.people.slice(1).map((p,i)=>esc(p.name)+" · "+(p.settled?"settled":fmt(shares[i+1]/100))).join(" / ");
    return `<button data-split="${esc(tx.id)}"><span>${esc(tx.merchant)} · ${esc(tx.date)}<small>${owed}</small></span><b>You · ${fmt(mine)}</b></button>`;
  }).join("");
  return `<details class="card splits-overview"><summary>Shared bills · ${bills.length} <b>${fmt(outstanding/100)} outstanding</b></summary>
    <p>All months · Open a bill to mark repayments. Spending still shows the full amount you paid.</p>${entries}</details>`;
}

function showSplit(tx){
  if(!tx||!canRelabel(tx))return;
  const colors=["#91e0c0","#baa6ff","#ffb588","#86cfff","#ff91b5","#ede08a","#8ee3eb","#e5b7fc"];
  const plan=tx.split?JSON.parse(JSON.stringify(tx.split)):{
    mode:tx.items?.length?"items":"equal",
    people:[{name:"You",percent:50},{name:"Friend",percent:50}],
    lines:(tx.items||[]).map(i=>({price:i.price,owner:0,full:false}))
  };
  const dialog=document.createElement("dialog");
  dialog.className="split-sheet";
  document.body.append(dialog);
  dialog.onclose=()=>dialog.remove();
  const q=s=>dialog.querySelector(s);
  const personName=i=>plan.people[i].name.trim()||(i?"Friend "+i:"You");
  function save(value){
    try{
      if(!state.transactions.includes(tx))throw Error("Reopen this bill to load the latest changes.");
      persistBrowserTransactions(state.transactions.map(t=>t===tx?{...t,split:value}:t));
      dialog.close();
      render();
    }catch(error){q("[role=status]").textContent=error.message;}
  }
  function draw(){
    const byItem=plan.mode==="items";
    dialog.innerHTML=`<header><div><small>${esc(tx.merchant)} · You paid ${fmt(tx.amount)}</small><h2>Split bill</h2></div><button class="secondary" data-close>Close</button></header>
      <div class="split-modes">${[["equal","Equal"],["percent","Percentage"],["items","By item"]].map(([id,name])=>`<button data-mode="${id}" aria-pressed="${plan.mode===id}">${name}</button>`).join("")}</div>
      <div class="share-summary" aria-live="polite"></div>
      <div class="split-members">${plan.people.map((person,i)=>`<div style="--who:${colors[i]}">
        <i></i><input data-person="${i}" aria-label="Person ${i+1}" maxlength="40" value="${esc(person.name)}" ${i?"":"readonly"}>
        ${plan.mode==="percent"?`<label><input aria-label="Share ${i+1}" inputmode="decimal" data-pct="${i}" value="${esc(person.percent)}"> %</label>`:""}
        ${i&&plan.people.length>2?`<button class="remove-person" aria-label="Remove person ${i+1}" data-minus="${i}">×</button>`:""}</div>`).join("")}
      ${plan.people.length<8?'<button class="pay-switch" data-plus>＋ Add person</button>':""}</div>
      ${byItem?`<h3>Who gets each item?</h3><p>For a buy-one-get-one offer, enter both original prices. Tick “Full price” for items outside the offer. The remaining bill is divided in proportion to the original prices.</p>
        ${plan.lines.length?"":'<p>Edit the expense in History to add items, or choose Percentage above.</p>'}
        ${plan.lines.map((line,i)=>`<section class="split-item"><strong>${esc(tx.items[i].name)}</strong>
          <div><label>Original total ₹<input data-weight="${i}" inputmode="decimal" value="${esc(line.price)}"></label>
          <label>Belongs to<select data-owner="${i}"><option value="-1">Everyone</option>${plan.people.map((p,j)=>`<option value="${j}" ${line.owner===j?"selected":""}>${esc(personName(j))}</option>`).join("")}</select></label></div>
          <label class="paid-check"><input type="checkbox" data-full="${i}" ${line.full?"checked":""}> Full price</label></section>`).join("")}`:""}
      <p role="status"></p><div class="split-due"></div>
      <p>Track repayments here. Marking a share paid doesn’t add another transaction.</p>
      <button class="primary" data-save-split>Save split</button>
      ${tx.split?'<button class="pay-switch" data-clear>Remove split</button>':""}`;
    update();
  }
  function update(){
    const feedback=q("[role=status]"),summary=q(".share-summary"),due=q(".split-due"),saveBtn=q("[data-save-split]");
    try{
      const shares=splitShares(tx,plan),total=shares.reduce((a,b)=>a+b,0);
      let from=0;
      const ring=shares.map((v,i)=>{const a=from;from+=v*100/total;return colors[i]+" "+a+"% "+from+"%";}).join(",");
      summary.innerHTML=`<div class="share-ring" style="background:conic-gradient(${ring})"><b>${plan.people.length} people</b></div><div><small>Your share</small><strong>${fmt(shares[0]/100)}</strong><small>Others · ${fmt((total-shares[0])/100)}</small></div>`;
      if(plan.mode==="items"){
        const difference=plan.lines.reduce((s,l)=>s+Math.round(l.price*100),0)-total;
        if(difference)summary.innerHTML+=`<small>${fmt(Math.abs(difference)/100)} ${difference>0?"discount":"extra cost"} shared across eligible items</small>`;
      }
      due.innerHTML=shares.map((amount,i)=>`<div><span><i style="--who:${colors[i]}"></i>${esc(personName(i))}</span><b>${fmt(amount/100)}</b>
        ${i&&amount?`<label class="paid-check"><input type="checkbox" data-paid="${i}" ${plan.people[i].settled?"checked":""}> Repaid</label>`:""}</div>`).join("");
      const names=plan.people.map(p=>p.name.trim().toLowerCase());
      if(names.includes("")||new Set(names).size!==names.length)throw Error("Give each person a distinct name.");
      feedback.textContent="";
      saveBtn.disabled=false;
    }catch(error){summary.textContent=due.textContent="";feedback.textContent=error.message;saveBtn.disabled=true;}
  }
  function resetPaid(){for(const p of plan.people)p.settled=false;}
  dialog.oninput=e=>{
    const {dataset:d,value,checked}=e.target;
    if(d.paid!=null){plan.people[d.paid].settled=checked;return;}
    if(d.person!=null){
      plan.people[d.person].name=value;
      dialog.querySelectorAll("[data-owner]").forEach(select=>select.options[Number(d.person)+1].text=personName(Number(d.person)));
    }
    if(d.pct!=null)plan.people[d.pct].percent=parseRupees(value);
    if(d.weight!=null)plan.lines[d.weight].price=parseRupees(value);
    if(d.owner!=null)plan.lines[d.owner].owner=Number(value);
    if(d.full!=null)plan.lines[d.full].full=checked;
    resetPaid();
    update();
  };
  dialog.onclick=e=>{
    const button=e.target.closest("button");
    if(!button)return;
    const d=button.dataset;
    if("close" in d)return dialog.close();
    if("clear" in d){if(confirm("Remove this split and its repayment marks?"))save(undefined);return;}
    if("saveSplit" in d){if(!button.disabled)save(plan);return;}
    if(d.mode){
      if(d.mode===plan.mode)return;
      plan.mode=d.mode;
    }else{
      if("plus" in d)plan.people.push({name:"Friend "+plan.people.length,percent:0});
      if(d.minus!=null){
        const index=Number(d.minus);
        plan.people.splice(index,1);
        for(const line of plan.lines)line.owner=line.owner===index?-1:line.owner>index?line.owner-1:line.owner;
      }
      const weights=apportion(10000,plan.people.map(()=>1));
      plan.people.forEach((p,i)=>p.percent=weights[i]/100);
    }
    resetPaid();
    draw();
  };
  draw();
  dialog.showModal();
}

function orders(){
 return '<div class="expenses-heading"><div class="flex-title"><h1 class="screen-title">History</h1><button class="pay-switch" data-tab="sources">Export &amp; restore</button></div><p class="page-subtitle">Tap a category to personalise your history.</p></div>'+
 '<div class="expense-toolbar"><button class="primary" id="manualOrder">+ Expense</button><button class="secondary" id="manualCredit">+ Credit</button><button class="secondary" data-bank>Import bank alerts</button><details class="expense-tools"><summary>Tools <span aria-hidden="true">⌄</span></summary><div class="expense-tool-menu"><button class="secondary" id="manualLite">+ UPI Lite top-up</button><button class="secondary" data-scan-pay>Scan and Pay</button><button class="secondary" id="merchantIconsBtn">Merchant icons</button><button class="secondary" id="syncBtn">Encrypted sync</button><button class="secondary" id="addCategoryBtn">Create custom category</button></div></details></div>'+
 '<div class="invoice-pair">'+zeptoButton()+amazonButton()+'</div>'+
 '<section class="card order-filters"><label class="order-search-label"><input id="orderSearch" type="search" aria-label="Search history" placeholder="Search history" autocomplete="off"></label>'+
 '<details id="orderFilterDetails" class="filter-details"><summary aria-label="Filters and sorting">Filters <span id="orderFilterCount" class="filter-count" hidden></span></summary>'+
 '<div class="filter-grid"><label class="filter-category">Category<select id="orderCategory"><option value="">All categories</option>'+categoryOptions("")+'</select></label>'+
 '<label class="filter-date">From<input id="orderFrom" type="date"></label><label class="filter-date">To<input id="orderTo" type="date"></label>'+
 '<label class="filter-sort">Sort by<select id="orderSort"><option value="newest">Newest</option><option value="oldest">Oldest</option><option value="high">Highest amount</option><option value="low">Lowest amount</option></select></label>'+
 '<button class="secondary filter-clear" id="clearOrderFilters">Clear filters</button></div></details></section>'+
 '<section class="order-summary" id="orderSummary" role="status"><div><span class="summary-label">History</span><strong id="orderCount">0 expenses</strong></div><div class="summary-total"><span class="summary-label">Debits</span><strong id="orderTotal">'+fmt(0)+'</strong></div><div class="summary-total"><span class="summary-label">Credits</span><strong id="creditTotal"></strong></div></section>'+
 (state.transactions.some(needsCategory)?'<button class="review-filter" aria-pressed="false" id="reviewOnly">Review categories · '+state.transactions.filter(needsCategory).length+'</button>':"")+
 splitOverview()+
 '<section class="card order-results" id="orderResults">'+
 [...state.transactions].sort((a,b)=>(b.date||"").localeCompare(a.date||"")).map(tx=>'<div class="order-entry" data-tx-id="'+esc(tx.id)+'">'+transactionRow(tx,true)+purchaseTools(tx)+pendingPaymentActions(tx)+'<div id="edit-'+esc(tx.id)+'" hidden></div></div>').join("")+
 '<div id="noOrderResults" class="expense-empty" hidden><span class="empty-symbol" aria-hidden="true">＋</span><h2 id="emptyTitle">No transactions yet</h2><p id="emptyDescription">Record a purchase, salary or refund to get started.</p><button class="secondary" id="emptyAddExpense">Add first expense</button></div></section>';
}
function filterOrders(){
 const value=id=>document.getElementById(id)?.value||"";
 const filters={review:document.getElementById("reviewOnly")?.getAttribute("aria-pressed")==="true",search:value("orderSearch"),category:value("orderCategory"),from:value("orderFrom"),to:value("orderTo")},sort=value("orderSort"),root=document.getElementById("orderResults");
 if(!root)return;
 const rows=[...root.querySelectorAll(".order-entry")],byId=new Map(state.transactions.map(t=>[t.id,t]));
 rows.sort((a,b)=>{const x=byId.get(a.dataset.txId),y=byId.get(b.dataset.txId);return sort==="high"?y.amount-x.amount:sort==="low"?x.amount-y.amount:sort==="oldest"?(x.date+(x.time||"")).localeCompare(y.date+(y.time||"")):(y.date+(y.time||"")).localeCompare(x.date+(x.time||""));});
 let count=0,total=0,credits=0;
 for(const row of rows){const tx=byId.get(row.dataset.txId);row.hidden=!expenseMatches(tx,filters);if(!row.hidden){count++;if(tx.creditKind) credits+=Number(tx.amount); else if(!tx.liteFundingID && !tx.liteSummaryCount && !tx.upiPending) total+=Number(tx.amount);}root.appendChild(row);}
 document.getElementById("orderCount").textContent=count+(count===1?" transaction":" transactions");
 document.getElementById("orderTotal").textContent=fmt(total);
 document.getElementById("creditTotal").textContent=fmt(credits);
 const activeCount=Number(!!filters.category)+Number(!!filters.from)+Number(!!filters.to)+Number(sort!=="newest");
 const indicator=document.getElementById("orderFilterCount");indicator.textContent=activeCount;indicator.hidden=!activeCount;
 const empty=document.getElementById("noOrderResults"),first=state.transactions.length===0;
 empty.hidden=count!==0;
 document.getElementById("emptyTitle").textContent=first?"No transactions yet":"No matching transactions";
 document.getElementById("emptyDescription").textContent=first?"Record a purchase, salary or refund to get started.":"Try another search or clear your filters.";
 document.getElementById("emptyAddExpense").hidden=!first;
 root.appendChild(empty);
}
async function cropMerchantPhoto(file){
 if(!file||file.size>25_000_000)throw Error("Choose an image smaller than 25 MB");
 const url=URL.createObjectURL(file);
 try{
  const img=new Image();img.src=url;await img.decode();
  const side=Math.min(img.naturalWidth,img.naturalHeight);if(!side)throw Error("Invalid image");
  const c=document.createElement("canvas");c.width=c.height=160;const ctx=c.getContext("2d");
  ctx.fillStyle="white";ctx.fillRect(0,0,160,160);ctx.drawImage(img,(img.naturalWidth-side)/2,(img.naturalHeight-side)/2,side,side,0,0,160,160);
  const data=c.toDataURL("image/jpeg",0.8);if(!validIcon(data))throw Error("Could not create icon");return data;
 }finally{URL.revokeObjectURL(url);}
}
function refreshMerchantIcons(){
 for(const row of document.querySelectorAll(".tx-row")){
  const tx=state.transactions.find(t=>t.id===row.dataset.id),icon=row.querySelector(".tx-icon");
  if(tx&&icon)icon.innerHTML=merchantIconMarkup(tx.merchant,categoryMeta(tx.category).emoji);
 }
}
function showMerchantIcons(){
 if(document.getElementById("merchantIconDialog"))return;
 const dialog=document.createElement("dialog");dialog.id="merchantIconDialog";dialog.className="personalization-dialog";
 dialog.innerHTML='<h2>Merchant icons</h2><p>Choose a merchant and a photo. Only a 160 × 160 cropped JPEG is saved locally.</p><label>Merchant<input id="iconMerchant" list="knownMerchants" maxlength="200"></label><datalist id="knownMerchants">'+[...new Set(state.transactions.map(t=>t.merchant))].map(m=>'<option value="'+esc(m)+'"></option>').join("")+'</datalist><label>Photo / logo<input id="iconFile" type="file" accept="image/*"></label><div id="iconPreview" class="icon-preview"></div><p id="iconStatus" role="status"></p><div class="actions"><button class="primary" id="saveIcon" disabled>Save icon</button><button class="secondary" id="removeIcon">Remove icon</button><button class="secondary" id="closeIcon">Close</button></div>';
 document.body.appendChild(dialog);let draft=null;const q=id=>dialog.querySelector("#"+id),status=m=>q("iconStatus").textContent=m;
 const show=()=>{const icon=draft||merchantIcon(q("iconMerchant").value);q("iconPreview").innerHTML=icon?'<img alt="Icon preview" src="'+esc(icon)+'">':"No custom icon";q("saveIcon").disabled=!draft||!merchantKey(q("iconMerchant").value);};
 q("iconMerchant").addEventListener("input",show);
 q("iconFile").addEventListener("change",async e=>{try{draft=await cropMerchantPhoto(e.target.files[0]);status("Review the center crop.");}catch(err){draft=null;status(err.message);}show();});
 q("saveIcon").onclick=()=>{try{setMerchantIcon(q("iconMerchant").value,draft);draft=null;refreshMerchantIcons();status("Saved.");show();}catch(e){status(e.message);}};
 q("removeIcon").onclick=()=>{try{setMerchantIcon(q("iconMerchant").value,null);draft=null;refreshMerchantIcons();status("Default icon restored.");show();}catch(e){status(e.message);}};
 q("closeIcon").onclick=()=>dialog.close();dialog.addEventListener("close",()=>dialog.remove());dialog.showModal();show();
}

// Manual entry and draft recovery
function entryScreen() {
  const draft = state.draft;
  return `<h1 class="screen-title">${draft ? draft.creditKind ? "Add credit" : draft.liteTopUp ? "UPI Lite top-up" : "Add expense" : "New transaction"}</h1>
    ${state.receiptText ? `<details class="card"><summary>Previous draft notes</summary><pre style="white-space:pre-wrap;overflow-wrap:anywhere">${esc(state.receiptText)}</pre></details>` : ""}
    ${draft ? `<section class="card">${draft.repeated?'<p class="repeat-note">New record only. No payment will be sent. Check the date, time and payment source.</p>':""}${expenseEditor(draft,"import")}</section>` : `<section class="card entry-options">
      <button class="primary" data-new="expense">Add expense</button>
      <button class="secondary" data-new="credit">Add credit</button>
      <button class="secondary" data-bank>Import bank alerts</button>
      ${zeptoButton()}${amazonButton()}
      <button class="secondary" data-new="lite">UPI Lite top-up</button>
      <button class="secondary" data-scan-pay>Scan and Pay</button>
    </section>`}
    ${draft||state.receiptText ? '<button class="secondary" id="discardImportDraft">Discard draft</button>' : ""}
    <p id="draftStatus" class="eyebrow" role="status">${draft?"Your draft is saved on this device.":""}</p>`;
}

function subcategoryOptions(category,selected){
 const subs=categoryMeta(category).subs||[];
 const values=selected&&!subs.includes(selected)?[selected,...subs]:subs;
 return '<option value="">General / unspecified</option>'+values.map(s=>'<option value="'+esc(s)+'" '+(s===selected?'selected':'')+'>'+esc(s)+'</option>').join("");
}
function categoryFields(category,subcategory,item=false){
 const catAttr=item?"data-item-cat":"data-category",subAttr=item?"data-item-sub":"data-subcategory";
 return '<div class="category-fields"><label>Find category or subcategory<input data-cat-search placeholder="e.g. FASTag, dal, puja"></label><label>Category<select '+catAttr+'>'+categoryOptions(category)+'</select></label><label>Subcategory<select '+subAttr+'>'+subcategoryOptions(category,subcategory)+'</select></label><button type="button" class="secondary" data-create-sub>+ Custom subcategory</button></div>';
}
function bindCategorySearch(form){
 form.addEventListener("click",e=>{if(!e.target.closest("[data-create-sub]"))return;const group=e.target.closest(".category-fields"),[cat,sub]=group.querySelectorAll("select");const name=prompt("New subcategory under "+categoryMeta(cat.value).name);if(name===null)return;try{const selected=addCustomSubcategory(cat.value,name);sub.innerHTML=subcategoryOptions(cat.value,selected);sub.value=selected;}catch(err){alert(err.message);}});
 form.addEventListener("input",e=>{
  if(!e.target.matches("[data-cat-search]"))return;
  const group=e.target.closest(".category-fields"),cat=group.querySelector("select"),sub=group.querySelectorAll("select")[1],q=e.target.value.trim().toLowerCase(),previous=cat.value;
  const matches=allCategories().filter(c=>!q||c.name.toLowerCase().includes(q)||(c.subs||[]).some(s=>s.toLowerCase().includes(q)));
  const current=allCategories().find(c=>c.id===previous);
  if(current&&!matches.some(c=>c.id===previous))matches.unshift(current);
  cat.innerHTML=matches.map(c=>'<option value="'+esc(c.id)+'" '+(c.id===previous?'selected':'')+'>'+esc(c.name)+'</option>').join("");
  const selected=sub.value;sub.innerHTML=subcategoryOptions(cat.value,selected);
 });
 form.addEventListener("change",e=>{
  if(!e.target.matches("[data-category],[data-item-cat]"))return;
  const group=e.target.closest(".category-fields"),sub=group.querySelectorAll("select")[1];sub.innerHTML=subcategoryOptions(e.target.value,"");
 });
}
function categoryOptions(selected){return allCategories().map(c=>'<option value="'+esc(c.id)+'" '+(c.id===selected?'selected':'')+'>'+esc(c.emoji+" "+c.name)+'</option>').join("");}

function itemEditor(item={name:"",quantity:1,price:"",category:"Other"}){
 return '<div class="expense-item" data-item-id="'+esc(item.id||"")+'"><label>Product<input data-item-name value="'+esc(item.name)+'" placeholder="e.g. Persimmon 500 g"></label><label>Pack count<input data-item-qty type="number" min="0.001" step="any" value="'+esc(item.quantity??1)+'"></label><label>Line total ₹<input data-item-price type="number" min="0.01" step="0.01" value="'+esc(item.price)+'"></label>'+categoryFields(item.category,item.subcategory,true)+'<label>Comparison name (optional)<input data-product-alias value="'+esc(item.productAlias||"")+'" placeholder="Same product name, no pack size"></label><button type="button" class="secondary" data-remove-item>Remove</button></div>';
}

function receiptEvidence(tx){
 const r=tx.receipt;if(!r)return "";
 const numbers=[["Subtotal",r.subtotal],["Fees",r.fees],["Discount",r.discount],["Tax (may be included)",r.tax]].filter(([,v])=>v!==null&&v!==undefined);
 return '<div class="receipt-evidence"><p class="eyebrow">Extracted evidence · '+esc(r.adapter)+(r.invoiceNumber?' · '+esc(r.invoiceNumber):'')+'</p>'+numbers.map(([k,v])=>'<p class="eyebrow">'+esc(k)+': '+fmt(v)+'</p>').join("")+(r.warnings||[]).map(w=>'<p class="eyebrow">'+esc(w)+'</p>').join("")+'</div>';
}
function expenseEditor(tx,mode){
 if(tx.creditKind) return creditEditor(tx,mode);
 if(tx.liteTopUp) return liteTopUpEditor(tx,mode);
 return '<form class="expense-editor" data-expense-mode="'+mode+'" data-expense-id="'+esc(tx.id)+'"><div class="expense-fields"><label>Merchant<input required data-merchant value="'+esc(/^unknown$/i.test(tx.merchant||"")?"":tx.merchant)+'" placeholder="Confirm merchant"></label><label>Purchase date<input required type="date" data-date value="'+esc(/^\d{4}-\d{2}-\d{2}$/.test(tx.date||"")?tx.date:"")+'"></label><label>Time<input type="time" data-time value="'+esc(tx.time||"")+'"></label><label>Amount paid ₹<input required data-amount inputmode="decimal" value="'+esc(tx.draftAmount ?? (tx.amount||""))+'"></label>'+categoryFields(tx.category,tx.subcategory)+liteFundingField(tx)+'</div>'+receiptEvidence(tx)+'<p class="eyebrow">Include the size in the name (e.g. 500 g). Enter the number of packs and their combined price. For a shared offer, use original item prices and enter what you paid above.</p><div data-items>'+ (tx.items||[]).map(itemEditor).join("")+'</div><button type="button" data-add-item class="secondary">+ Add item</button><div data-repeat></div><p data-reconcile role="status" class="eyebrow"></p><button type="submit" class="primary">Save expense</button><button type="submit" data-and-split class="secondary">Save &amp; split bill</button></form>';
}

function readExpenseForm(form,original){
 const val=(q)=>form.querySelector(q).value;
 const details = {merchant:val("[data-merchant]"),date:val("[data-date]"),amount:parseRupees(val("[data-amount]")) ?? 0, draftAmount:val("[data-amount]")};
 if(form.querySelector("[data-credit]")) return {...original,...details,creditKind:val("[data-credit]"),category:"Other",items:[]};
 if(form.hasAttribute("data-lite-topup")) return {...original,...details,liteTopUp:true,category:"Other",items:[]};
 return {...original,...details,time:val("[data-time]")||undefined,liteFundingID:form.querySelector("[data-lite-funding]")?.value || null,category:val("[data-category]"),subcategory:val("[data-subcategory]")||null,items:[...form.querySelectorAll(".expense-item")].map(row=>({id:row.dataset.itemId||uid(),name:row.querySelector("[data-item-name]").value.trim(),quantity:Number(row.querySelector("[data-item-qty]").value),price:Number(row.querySelector("[data-item-price]").value),category:row.querySelector("[data-item-cat]").value,subcategory:row.querySelector("[data-item-sub]").value||null,productAlias:row.querySelector("[data-product-alias]").value.trim()||null,confidence:"high"})),createdAt:original.createdAt||new Date().toISOString()};
}

function commitExpense(form,andSplit=false){
 const editing=form.dataset.expenseMode==="edit";
 const original=editing?state.transactions.find(t=>t.id===form.dataset.expenseId):state.draft;
 if(!original)return;
 const tx=readExpenseForm(form,original);
 tx.merchant=tx.merchant.trim();
 if(canRelabel(tx)){
   if(editing&&(tx.category!==original.category||tx.subcategory!==original.subcategory))tx.categoryConfirmed=true;
   const preference=!editing&&merchantRule(tx.merchant);
   if(preference && preference.category===tx.category && (preference.subcategory||null)===tx.subcategory){
     tx.merchantRef=tx.merchant;
     tx.merchant=preference.name;
     tx.categoryConfirmed=true;
   }
 }
 delete tx.draftAmount;
 delete tx.repeated;
 const error=validateExpense(tx);
 if(error){alert(error);return;}
 const sum=tx.items.reduce((n,i)=>n+Math.round(i.price*100),0),paid=Math.round(tx.amount*100);
 if(!andSplit&&sum>0&&sum!==paid&&!confirm("Item totals differ from amount paid by "+fmt(Math.abs(sum-paid)/100)+". This may be fees or discounts. Save anyway?"))return;
 if(tx.split && (original.amount!==tx.amount || JSON.stringify((original.items||[]).map(i=>[i.id,i.name,i.price,i.quantity]))!==JSON.stringify(tx.items.map(i=>[i.id,i.name,i.price,i.quantity])))){
   if(!confirm("This changes a shared bill. Clear the previous split and review new shares?"))return;
   delete tx.split;
   andSplit=true;
 }
 const dupe=!editing&&findDuplicate(tx);
 if(dupe&&!confirm("Possible duplicate: "+dupe.merchant+" "+fmt(dupe.amount)+". Keep both?"))return;
 const next=editing?state.transactions.map(t=>t.id===tx.id?tx:t):[tx,...state.transactions];
 // Persist first, so a failed write cannot discard the draft or existing records.
 try{persistBrowserTransactions(next);}catch(e){alert("Could not save: "+e.message+". Your draft remains open.");return;}
 state.transactions=next;
 if(!editing){state.draft=null;state.receiptText="";persistImportDraft();}
 state.tab="orders";render();
 if(andSplit)showSplit(tx);
}

function bindExpenseEditors(){
 document.querySelectorAll("form[data-expense-mode]").forEach(form=>{
   if(form.dataset.bound==="true")return;form.dataset.bound="true";
   const saveDraft = ()=>{
     if(form.dataset.expenseMode !== "import" || form.dataset.expenseId !== state.draft?.id) return;
     state.draft = readExpenseForm(form,state.draft);
     persistImportDraft();
   };
   if(form.querySelector("[data-credit]") || form.hasAttribute("data-lite-topup")) {
     form.addEventListener("input",saveDraft);
     form.addEventListener("change",saveDraft);
     form.onsubmit=e=>{e.preventDefault();commitExpense(form);};
     return;
   }
   bindCategorySearch(form);
   const merchant=form.querySelector("[data-merchant]"), category=form.querySelector("[data-category]"), sub=form.querySelector("[data-subcategory]");
   if(form.dataset.expenseMode==="import" && category.value==="Other" && !sub.value) {
     let custom=false;
     form.addEventListener("change",event=>{if(event.target===category||event.target===sub)custom=true;});
     form.querySelector("[data-create-sub]").addEventListener("click",()=>{custom=true;});
     merchant.addEventListener("change",()=>{
       if(custom)return;
       const guess=merchantDefaults(merchant.value.trim());
       category.value=guess.category;
       sub.innerHTML=subcategoryOptions(category.value,guess.subcategory);
       saveDraft();
     });
   }
   const reconcile=()=>{const tx=readExpenseForm(form,{}),sum=tx.items.reduce((n,i)=>n+Math.round(i.price*100),0),delta=Math.round(tx.amount*100)-sum;form.querySelector("[data-reconcile]").textContent=tx.items.length?"Items "+fmt(sum/100)+" · Difference "+fmt(delta/100):"No item details: expense counts toward spending, not product history.";};
   const repeat=form.querySelector("[data-repeat]");
   const previous=new Map();
   for(const tx of spendingRows())for(const item of tx.items||[]){
     if(item.name&&!previous.has(item.name))previous.set(item.name,item);
   }
   if(previous.size){
     repeat.innerHTML='<details><summary>Add a past product</summary><input type="search" aria-label="Past product" placeholder="Find by product name or brand"><div></div></details>';
     const search=repeat.querySelector("input"),matches=repeat.querySelector("div");
     search.oninput=()=>{
       const q=search.value.trim().toLowerCase();
       matches.replaceChildren();
       for(const [name,item] of previous){
         if(!(name+" "+(item.productAlias||"")).toLowerCase().includes(q))continue;
         const button=document.createElement("button");
         button.type="button";
         button.textContent=name;
         button.onclick=()=>{
           const list=form.querySelector("[data-items]");
           list.insertAdjacentHTML("beforeend",itemEditor({...item,id:uid(),price:"",quantity:1}));
           repeat.querySelector("details").open=false;
           list.lastElementChild.querySelector("[data-item-price]").focus();
           reconcile();
           saveDraft();
         };
         matches.append(button);
         if(matches.childElementCount>=8)break;
       }
       if(!matches.childElementCount)matches.textContent="No matching past items.";
     };
     search.oninput();
   }
   form.addEventListener("input",reconcile);
   form.addEventListener("input",saveDraft);
   form.addEventListener("change",saveDraft);
   form.addEventListener("click",e=>{if(e.target.closest("[data-add-item]")){form.querySelector("[data-items]").insertAdjacentHTML("beforeend",itemEditor());reconcile();saveDraft();}if(e.target.closest("[data-remove-item]")){e.target.closest(".expense-item").remove();reconcile();saveDraft();}});
   form.addEventListener("submit",e=>{e.preventDefault();commitExpense(form,e.submitter?.hasAttribute("data-and-split"));});reconcile();
 });
}

// ─── Insights screen ──────────────────────────────────────────────────────────
function monthReport(rows,month) {
  const confirmed=rows.filter(t=>!t.upiPending&&t.date?.startsWith(month+"-"));
  const purchases=spendingFor(confirmed);
  const credits=confirmed.filter(t=>t.creditKind);
  const sum=list=>list.reduce((s,t)=>s+Math.round(t.amount*100),0)/100;
  const spend=sum(purchases),received=sum(credits),refunds=sum(credits.filter(t=>t.creditKind==="Refund"));
  return {month,purchases,credits,spend,received,refunds,net:Math.round((received-spend)*100)/100,
    bank:sum(confirmed.filter(t=>!t.creditKind&&!t.liteFundingID&&!t.liteSummaryCount))};
}
function insights() {
  const priceAlerts = computePriceInsights(spendingRows());
  const alertHtml = priceAlerts.length ? priceAlerts.map(a=>{
    const change=a.pct===0?"Unchanged":a.pct>0?"Increased":"Decreased";
    const unit=a.unit==="unspecified"?"recorded pack (size unconfirmed)":a.unit;
    const cheapest=[...a.events].sort((x,y)=>x.price-y.price)[0];
    return '<section class="card insight-card"><div class="insight-top"><span>'+change+'</span><strong>'+(a.pct>0?"+":"")+a.pct+'%</strong></div><h3>'+esc(a.itemName)+'</h3><p>'+fmt(a.prevPrice)+' → '+fmt(a.latestPrice)+' / '+esc(unit)+'</p><p>'+a.events.length+' observations · Lowest recorded: '+esc(cheapest.merchant)+' '+fmt(cheapest.price)+'</p>'+a.events.map(e=>'<div class="item-row"><span>'+esc(e.date+' · '+e.merchant)+'</span><strong>'+fmt(e.price)+'</strong></div>').join("")+'</section>';
  }).join("") : '<section class="card insight-card"><h3>No comparable purchases yet</h3><p>Add two dated purchases of the same product and compatible size to see its history, across retailers.</p></section>';

  const selected=state.insightMonth||state.dashboardMonth;
  const dateFor=m=>new Date(m+"-01T12:00:00");
  const label=m=>dateFor(m).toLocaleDateString("en-IN",{month:"long",year:"numeric"});
  const anchor=state.chartEnd||selected;
  const history=Array.from({length:6},(_,i)=>{
    const d=dateFor(anchor);d.setMonth(d.getMonth()+i-5);
    return monthReport(state.transactions,localDate(d).slice(0,7));
  });
  const peak=Math.max(...history.flatMap(r=>[r.received,r.spend]));
  const current=monthReport(state.transactions,selected);
  const {purchases,credits,spend,received,refunds,net,bank}=current;
  const date=dateFor(selected);date.setMonth(date.getMonth()-1);
  const previous=localDate(date).slice(0,7);
  const cutoff=selected===localDate().slice(0,7)?new Date().getDate():31;
  const throughDay=rows=>rows.filter(t=>Number(t.date.slice(-2))<=cutoff);
  const last=monthReport(throughDay(state.transactions),previous);
  const diff=Math.round((monthReport(throughDay(state.transactions),selected).spend-last.spend)*100)/100;
  const categories=totalsByCategory(purchases);
  const merchants=totalsByMerchant(purchases);
  const subcategories=totalsBySubcategory(purchases);
  const compared=last.spend&&throughDay(purchases).length ?
    `${diff===0?"Unchanged":fmt(Math.abs(diff))+(diff>0?" more":" less")} than ${label(previous)}${cutoff<31?" through day "+cutoff:""}.`:
    "Record spending in both months to compare.";
  const series=(value,name)=>`<i class="${name}" style="height:${value?Math.max(2,value/peak*100):0}%"></i>`;
  const lines=rows=>rows.map(t=>`<div class="flex-title breakdown"><span>${esc(t.merchant)} · ${esc(t.date.slice(-2))} ${esc(t.creditKind||"")}</span><strong>${fmt(t.amount)}</strong></div>`).join("");
  const latest=state.transactions.filter(t=>!t.upiPending&&/^\d{4}-\d\d-/.test(t.date)).map(t=>t.date.slice(0,7)).sort().at(-1);
  return `<div class="flex-title insight-head"><h1 class="screen-title">Insights</h1>
    <div class="month-switch"><button class="secondary" data-period="-1" aria-label="Earlier month">‹</button>
    <button class="secondary" data-period="0" aria-label="Insights for this month">${label(selected)}</button>
    <button class="secondary" data-period="1" aria-label="Later month">›</button></div></div>
    ${priceLab()}
    <div class="insight-grid">
    <section class="card pulse">
      <span class="eyebrow">Credits minus spending</span><div class="net-value ${net<0?"shortfall":""}">${fmt(net)}</div>
      <div class="flow-pair"><div><i class="dot"></i> Credits<strong>${fmt(received)}</strong></div>
      <div><i class="dot peach"></i> Spending<strong>${fmt(spend)}</strong></div></div>
      <p>${compared}</p>
      <details><summary>How these totals work</summary>
        <p>Credits include ${fmt(refunds)} in refunds. Spending counts UPI Lite purchases when you use the wallet. Bank and other debits of ${fmt(bank)} include top-ups and identified card repayments. Pending payments are excluded.</p>
        ${lines(credits)}</details>
    </section>
    <section class="card trend"><h2>Six months at a glance</h2>
      <p>Select a month to explore its totals.</p>
      <div class="flow-chart">${history.map((r,i)=>`<button data-period-month="${r.month}" aria-pressed="${r.month===selected}" style="--index:${i}" aria-label="${label(r.month)}, credits ${fmt(r.received)}, spending ${fmt(r.spend)}">
        <span>${series(r.received,"in")}${series(r.spend,"out")}</span>
        ${dateFor(r.month).toLocaleDateString("en-IN",{month:"short"})}</button>`).join("")}</div>
      <small><i class="dot"></i> Credits &nbsp; <i class="dot peach"></i> Spending &nbsp; · &nbsp; Peak ${fmt(peak)}</small>
    </section>
    ${purchases.length?`<section class="card breakdown-list"><h2>Where it went</h2>
      <p>Open a category to see the breakdown.</p>
      ${categories.map(c=>`<details><summary><span class="flex-title"><span>${esc(c.name)}</span><strong>${fmt(c.value)}</strong></span>
      <span class="share-track"><span style="width:${spend?100*c.value/spend:0}%"></span></span></summary>
      ${subcategories.filter(s=>s.category===c.id).map(s=>`<div class="flex-title breakdown"><span>${esc(s.subcategory)}</span><span>${fmt(s.amount)}</span></div>`).join("")}</details>`).join("")}</section>
      <section class="card breakdown-list"><h2>Top merchants</h2><p>${purchases.length} purchases · ${fmt(spend/purchases.length)} on average</p>
        ${merchants.map(m=>`<details><summary>${esc(m.name)} <strong>${fmt(m.value)}</strong></summary>${lines(purchases.filter(t=>t.merchant===m.name))}</details>`).join("")}</section>`:
      `<section class="card blank-spend"><h2>No purchases in ${label(selected)}</h2>
        <p>Add an expense to see category and merchant breakdowns.</p>
        <div class="actions"><button class="primary" data-new="expense">Add expense</button>
        ${latest&&latest!==selected?`<button class="secondary" data-jump="${latest}">Go to ${label(latest)}</button>`:""}</div></section>`}
    </div>
    <details class="card prices"><summary>Product price history · All months (${priceAlerts.length})</summary>${alertHtml}</details>`;
}

// ─── Render ───────────────────────────────────────────────────────────────────
function moreScreen(tools) {
  const links = rows => rows.map(([id, label, symbol]) => `<button class="more-link" ${id === "pay" ? "data-scan-pay" : `data-tab="${id}"`}>
    <span class="more-icon" aria-hidden="true">${symbol}</span><span>${label}</span><span aria-hidden="true">›</span>
  </button>`).join("");
  return `<h1 class="screen-title">More</h1>
    <section class="card more-card"><h2>Money tools</h2>${links(tools.entries.slice(0,6))}</section>
    <section class="card more-card"><h2>Device &amp; data</h2>${links(tools.entries.slice(6))}</section>`;
}

function navigate(tab) {
  if (state.tab === tab) return;
  if (state.tab === "learn") history.replaceState(null, "", location.pathname + location.search);
  state.tab = tab;
  render();
  window.scrollTo(0,0);
}

function render() {
  const tools = window.MoneyLensTools;
  const extraPage = tools?.extraPages.has(state.tab);
  const activeTab = extraPage ? "more" : state.tab === "household" ? "dashboard" : state.tab;
  const toolTitle = tools?.entries.find(([id]) => id === state.tab)?.[1];
  document.querySelector("#app").innerHTML = `
    <div class="app-shell"><div class="phone">
      <header class="status"><span class="wordmark"><span class="brand-mark" aria-hidden="true">◔</span>MoneyLens</span></header>
      <main class="main">
        <section class="screen ${state.tab === "dashboard" ? "active" : ""}" id="dashboard">${dashboard()}</section>
        ${state.tab==="household" ? '<section class="screen active" id="household"></section>' : ""}
        ${state.tab==="more" && tools ? `<section class="screen active" id="more">${moreScreen(tools)}</section>` : ""}
        ${extraPage ? `<section class="screen active" id="toolScreen"><button class="secondary tool-back" data-tab="more">‹ More</button>
          <h1 class="screen-title">${esc(toolTitle)}</h1><div id="toolContent"></div></section>` : ""}
        <section class="screen ${state.tab === "orders"    ? "active" : ""}" id="orders">${orders()}</section>
        <section class="screen ${state.tab === "import"    ? "active" : ""}" id="import">${entryScreen()}</section>
        <section class="screen ${state.tab === "insights"  ? "active" : ""}" id="insights">${state.tab==="insights"?insights():""}</section>
      </main>
      <nav class="tabbar" aria-label="App navigation">
        ${[["dashboard","◔","Home"],["orders","☷","History"],["import","＋","Add"],["insights","◌","Insights"],["more","•••","More"]]
      .map(([id, icon, label]) => `
            <button class="tab ${activeTab === id ? "active" : ""}" data-tab="${id}" aria-label="${label}" ${activeTab === id ? 'aria-current="page"' : ""}>
              <span class="tab-icon" aria-hidden="true">${icon}</span><span class="tab-label">${label}</span>
            </button>`).join("")}
      </nav>
    </div></div>`;
  bindEvents();
  if(state.tab==="household") openHousehold(document.getElementById("household"));
  if(extraPage) tools.show(state.tab, document.getElementById("toolContent"), {
    categories:totalsByCategory, expenses:spendingRows(), today:localDate, money:fmt, escape:esc, id:uid,
    sync:showSyncDialog, backup:showBackup, pay:showScanPay, navigate
  });

}

function bindEvents() {
  document.querySelectorAll("[data-amazon]").forEach(button=>button.onclick=showAmazon);
  document.querySelectorAll("[data-zepto]").forEach(button=>button.onclick=showZepto);
  bindPriceLab();
  document.querySelectorAll("[data-split]").forEach(btn=>btn.onclick=()=>showSplit(state.transactions.find(t=>t.id===btn.dataset.split)));
  document.querySelectorAll("[data-bank]").forEach(button=>button.onclick=showBankImport);
  document.querySelectorAll("[data-relabel]").forEach(button=>button.onclick=e=>{
    e.stopPropagation();
    const tx=state.transactions.find(t=>t.id===button.dataset.relabel);
    if(tx)showMerchantEditor(tx);
  });
  document.querySelectorAll("[data-scan-pay]").forEach(button => button.onclick = showScanPay);
  for (const [selector,discard] of [["[data-pay-confirm]",false],["[data-pay-discard]",true]]) {
    document.querySelectorAll(selector).forEach(button => {
      button.onclick = () => {
        const id = discard ? button.dataset.payDiscard : button.dataset.payConfirm;
        const attempt=state.transactions.find(tx=>tx.id===id && tx.upiPending);
        if(!attempt)return;
        const funding=button.closest(".pending-review").querySelector("[data-lite-funding]")?.value;
        if (!confirm(discard ? "Have you checked that this attempt failed or was never sent, with no debit from your bank or UPI Lite? Leave it pending if unsure." :
          "Does your payment history show a successful payment of "+fmt(attempt.amount)+" to "+attempt.merchant+"?")) return;
        const next = discard ? state.transactions.filter(tx => tx.id !== id) :
          state.transactions.map(tx => tx.id === id ? {...tx,upiPending:false,upiRequest:undefined,
            upiReference:paymentReference(tx)||undefined,liteFundingID:funding||null} : tx);
        try {
          if(discard && paymentReference(attempt))sessionStorage.setItem("moneylens.closed-upi-reference",paymentReference(attempt));
          persistBrowserTransactions(next);render();
        }
        catch (error) { alert(error.message); }
      };
    });
  }
  document.querySelectorAll("[data-period],[data-period-month],[data-jump]").forEach(button=>button.onclick=()=>{
    const d=new Date((state.insightMonth||state.dashboardMonth)+"-01T12:00:00");
    const step=Number(button.dataset.period);
    if(step)d.setMonth(d.getMonth()+step);
    if(button.dataset.periodMonth)state.chartEnd??=state.insightMonth||state.dashboardMonth;
    state.insightMonth=button.dataset.periodMonth||button.dataset.jump||localDate(step?d:new Date()).slice(0,7);
    if(!button.dataset.periodMonth)state.chartEnd=state.insightMonth;
    render();
    document.querySelector("#insights [data-period-month][aria-pressed=true]")?.focus({preventScroll:true});
  });
  // Tab navigation
  document.querySelectorAll("[data-tab]").forEach(btn => {
    btn.addEventListener("click", () => navigate(btn.dataset.tab));
  });
  document.querySelectorAll("[data-month-step]").forEach(button => {
    button.onclick = () => {
      const step = Number(button.dataset.monthStep);
      const month = dashboardMonthDate();
      month.setMonth(month.getMonth() + step);
      state.dashboardMonth = localDate(step === 0 ? new Date() : month).slice(0,7);
      render();
    };
  });

  // Donut → detail sheet
  const donutBtn = document.getElementById("donutBtn");
  if (donutBtn) {
    const openSheet = () => {
      const rows = dashboardRows();
      const total = rows.reduce((s, tx) => s + tx.amount, 0);
      showChartDetailSheet(totalsByCategory(rows), total, rows);
    };
    donutBtn.addEventListener("click", openSheet);
    donutBtn.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") openSheet(); });
  }

  document.querySelector("#discardImportDraft")?.addEventListener("click", () => {
    if (!confirm("Discard your unfinished entry?")) return;
    state.receiptText = "";
    state.draft = null;
    persistImportDraft();
    render();
  });

  document.querySelectorAll("[data-log-again]").forEach(btn=>btn.onclick=()=>{
    const tx=state.transactions.find(t=>t.id===btn.dataset.logAgain);
    if(!tx||!canRelabel(tx))return;
    if((state.draft||state.receiptText)&&!confirm("Replace the unfinished Add draft with a new copy of this purchase?"))return;
    state.draft=repeatExpense(tx);
    state.receiptText="";
    persistImportDraft();
    navigate("import");
    window.scrollTo(0,0);
  });
  const startManualExpense=(kind)=>{
    if (!state.draft) {
      state.draft={id:uid(),merchant:kind==="lite"?"UPI Lite":"",date:localDate(),amount:0,category:"Other",items:[],source:"manual"};
      if (kind==="credit") state.draft.creditKind="Salary";
      if (kind==="lite") state.draft.liteTopUp=true;
      persistImportDraft();
    }
    state.tab="import";render();
  };
  document.querySelectorAll("[data-new]").forEach(btn=>btn.onclick=()=>startManualExpense(btn.dataset.new));
  document.getElementById("manualCredit")?.addEventListener("click",()=>startManualExpense("credit"));
  document.getElementById("manualLite")?.addEventListener("click",()=>startManualExpense("lite"));
  document.getElementById("manualOrder")?.addEventListener("click",startManualExpense);
  document.getElementById("emptyAddExpense")?.addEventListener("click",startManualExpense);
  document.getElementById("reviewOnly")?.addEventListener("click",e=>{const btn=e.currentTarget;btn.setAttribute("aria-pressed",String(btn.getAttribute("aria-pressed")!=="true"));filterOrders();});
  for(const id of ["orderSearch","orderCategory","orderFrom","orderTo","orderSort"]){
    const control=document.getElementById(id);control?.addEventListener("input",filterOrders);
    if(id!=="orderSearch")control?.addEventListener("change",filterOrders);
  }
  document.getElementById("clearOrderFilters")?.addEventListener("click",()=>{for(const id of ["orderSearch","orderCategory","orderFrom","orderTo"])document.getElementById(id).value="";document.getElementById("orderSort").value="newest";document.getElementById("reviewOnly")?.setAttribute("aria-pressed","false");filterOrders();});
  document.getElementById("merchantIconsBtn")?.addEventListener("click",showMerchantIcons);
  document.getElementById("syncBtn")?.addEventListener("click",showSyncDialog);
  filterOrders();
  bindExpenseEditors();


  // Orders: delete
  document.querySelectorAll("[data-delete]").forEach(btn => {
    btn.addEventListener("click", e => {
      e.stopPropagation();
      if (confirm("Remove this order?")) {
        const next=state.transactions.filter(tx => tx.id !== btn.dataset.delete);
        try{persistBrowserTransactions(next);render();}catch(e){alert("Delete failed: "+e.message);}
      }
    });
  });

  // Orders: toggle inline edit panel
  document.querySelectorAll(".tx-row").forEach(row => {
    row.addEventListener("click", () => {
      const id    = row.dataset.id;
      const panel = document.getElementById(`edit-${id}`);
      if(panel && !state.transactions.some(t=>t.id===id&&(t.upiPending||t.liteSummaryCount))){if(panel.hidden&&!panel.firstElementChild){const tx=state.transactions.find(t=>t.id===id);if(tx){panel.innerHTML=expenseEditor(tx,"edit");bindExpenseEditors();}}panel.hidden=!panel.hidden;}
    });
  });



  // Add custom category buttons (orders screen + any other)
  document.getElementById("addCategoryBtn")?.addEventListener("click", () => {
    showAddCategoryModal();
  });
  document.getElementById("openAddCategoryFromSheet")?.addEventListener("click", () => {
    showAddCategoryModal();
  });
}

// ─── Service worker ───────────────────────────────────────────────────────────
if (typeof navigator !== "undefined" && "serviceWorker" in navigator) {
  window.addEventListener("load", () => {
    navigator.serviceWorker.register("service-worker.js", {updateViaCache:"none"}).then(registration => {
      document.addEventListener("visibilitychange", () => {
        if (!document.hidden && navigator.onLine) registration.update().catch(() => {});
      });
    }).catch(() => {});
  });
  const controlled = Boolean(navigator.serviceWorker.controller);
  navigator.serviceWorker.addEventListener("controllerchange", () => {
    if (!controlled || document.querySelector(".update-app")) return;
    const notice = document.createElement("button");
    notice.className = "primary update-app";
    notice.textContent = "Update available · Reload MoneyLens";
    notice.onclick = () => location.reload();
    document.body.append(notice);
  });
}

if (typeof location !== "undefined" && location.hash.startsWith("#learn/")) state.tab = "learn";
render();
