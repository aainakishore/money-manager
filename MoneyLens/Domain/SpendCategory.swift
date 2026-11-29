import Foundation

public enum SpendCategory: String, CaseIterable, Codable, Identifiable, Hashable {
    case groceries
    case foodDelivery
    case shopping
    case beauty
    case supplements
    case clothing
    case bills
    case transport
    case subscriptions
    case electronics
    case travel
    case entertainment
    case medical
    case education
    case fitness
    case housing
    case household
    case domesticHelp
    case vehicle
    case insurance
    case taxes
    case finance
    case family
    case pets
    case festivals
    case gifts
    case charity
    case work
    case jewellery
    case digitalServices
    case agriculture
    case miscServices
    case other
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .groceries: "Groceries & staples"
        case .foodDelivery: "Food, dining & delivery"
        case .shopping: "General shopping"
        case .beauty: "Beauty & personal care"
        case .supplements: "Nutrition & supplements"
        case .clothing: "Clothing & footwear"
        case .bills: "Utilities & bills"
        case .transport: "Transport & commuting"
        case .subscriptions: "Subscriptions & memberships"
        case .electronics: "Electronics & technology"
        case .travel: "Travel & holidays"
        case .entertainment: "Entertainment & hobbies"
        case .medical: "Healthcare & pharmacy"
        case .education: "Education & career"
        case .fitness: "Fitness & sports"
        case .housing: "Housing & property"
        case .household: "Household & home essentials"
        case .domesticHelp: "Domestic help & services"
        case .vehicle: "Vehicle ownership"
        case .insurance: "Insurance & protection"
        case .taxes: "Taxes & government"
        case .finance: "Banking & financial charges"
        case .family: "Family & dependants"
        case .pets: "Pets & animals"
        case .festivals: "Festivals & religious"
        case .gifts: "Gifts & occasions"
        case .charity: "Charity & community"
        case .work: "Work & business"
        case .jewellery: "Jewellery & valuables"
        case .digitalServices: "Digital & communications"
        case .agriculture: "Garden, farm & rural"
        case .miscServices: "Professional & personal services"
        case .other: "Other & needs review"
        }
    }
    public var symbolName: String {
        switch self {
        case .groceries: "cart.fill"
        case .foodDelivery: "fork.knife"
        case .shopping: "bag.fill"
        case .beauty: "sparkles"
        case .supplements: "cross.case.fill"
        case .clothing: "tshirt.fill"
        case .bills: "doc.text.fill"
        case .transport: "car.fill"
        case .subscriptions: "repeat.circle.fill"
        case .electronics: "desktopcomputer"
        case .travel: "airplane"
        case .entertainment: "film"
        case .medical: "cross.case"
        case .education: "graduationcap"
        case .fitness: "dumbbell"
        case .housing: "house.fill"
        case .household: "basket.fill"
        case .domesticHelp: "hands.sparkles"
        case .vehicle: "steeringwheel"
        case .insurance: "shield.fill"
        case .taxes: "building.columns"
        case .finance: "indianrupeesign.circle"
        case .family: "person.2.fill"
        case .pets: "pawprint.fill"
        case .festivals: "flame.fill"
        case .gifts: "gift.fill"
        case .charity: "heart.fill"
        case .work: "briefcase.fill"
        case .jewellery: "diamond.fill"
        case .digitalServices: "wifi"
        case .agriculture: "leaf.fill"
        case .miscServices: "wrench.and.screwdriver"
        case .other: "square.grid.2x2.fill"
        }
    }
    public var subcategories: [String] {
        switch self {
        case .groceries: ["Fresh fruits","Leafy greens","Vegetables","Potatoes & roots","Rice & millets","Atta & flour","Dal & pulses","Dry beans & legumes","Milk","Curd & yogurt","Paneer & cheese","Eggs","Chicken","Mutton & meat","Fish & seafood","Cooking oil & ghee","Spices & masala","Salt & sugar","Dry fruits & nuts","Seeds","Tea & coffee supplies","Bread & bakery","Breakfast cereals","Snacks & namkeen","Pickles & chutneys","Papad & fryums","Sauces & condiments","Frozen food","Ready-to-cook","Beverages & juices","Water & packaged drinks","Organic produce","Sweets & mithai","Kirana supplies"]
        case .foodDelivery: ["Swiggy orders","Zomato orders","Restaurant meals","Dhaba & highway food","Street food & chaat","South Indian breakfast","North Indian meals","Thali & mess","Tiffin service","Office canteen","Cafe & coffee","Bakery & desserts","Pizza & burgers","Biryani & pulao","Momos & rolls","Ice cream","Buffet","Takeaway","Delivery fees","Food court","Celebration meals"]
        case .shopping: ["Amazon orders","Flipkart orders","Meesho orders","Department store","Local market","Bags & wallets","Watches","Accessories","Gifts & novelty","Stationery","Kitchen gadgets","Storage organisers","Home decor","Craft supplies","Imported goods","Online marketplace","Miscellaneous shopping"]
        case .beauty: ["Face cleanser","Moisturiser","Sunscreen","Serums & actives","Toner & essence","Face masks","Makeup","Lip care","Hair shampoo","Conditioner","Hair oil","Hair treatments","Body wash & soap","Deodorant & perfume","Oral care","Menstrual care","Hair removal","Salon & haircut","Spa & massage","Nail care","Beauty devices","Personal hygiene"]
        case .supplements: ["Whey & plant protein","Creatine","Vitamins","Minerals","Omega 3","Probiotics","Collagen","Electrolytes","Ayurvedic supplements","Sports nutrition","Nutrition bars","Fiber supplements","Medical nutrition"]
        case .clothing: ["Sarees","Salwar suits","Kurtas & kurtis","Lehengas","Ethnic wear","Western tops","T-shirts","Jeans & trousers","Dresses","Formal wear","Activewear","Innerwear","Sleepwear","Winterwear","Rainwear","Shoes & sneakers","Sandals & slippers","Tailoring & alterations","Fabric & dress material","School uniforms","Laundry & dry cleaning"]
        case .bills: ["Electricity","Piped gas","LPG cylinder","Water bill","Internet & broadband","Mobile prepaid","Mobile postpaid","DTH & cable","Municipal charges","Society maintenance","Waste collection","Generator charges","Credit card bill","EMI payment","Late fees","Utility recharge"]
        case .transport: ["Petrol","Diesel","CNG","EV charging","Ola & Uber","Rapido","Auto rickshaw","Local bus","BEST & city buses","Metro","Local train","Shared taxi","Office commute","FASTag & toll","Parking","Car rental","Bike rental","Cycle rental","Driver charges","Traffic challan"]
        case .subscriptions: ["Netflix","Prime Video","JioHotstar","SonyLIV","ZEE5","Spotify & music","YouTube Premium","Cloud storage","AI subscriptions","Software licences","News subscriptions","Gaming subscriptions","Shopping memberships","Professional memberships","App subscriptions"]
        case .electronics: ["Mobile phones","Laptop & Mac","Desktop PC","Tablet","Smartwatch","Earbuds & headphones","Chargers & cables","Power banks","Storage drives","Monitor","Keyboard & mouse","Networking","Camera & accessories","TV & audio","Computer repair","Mobile repair","Electronics warranty"]
        case .travel: ["Domestic flights","International flights","IRCTC train tickets","Tatkal booking","Intercity bus","Hotels","Homestays","Resorts","Travel packages","Visa fees","Passport fees","Travel insurance","Sightseeing","Airport transfers","Luggage","Travel SIM","Foreign exchange","Pilgrimage travel"]
        case .entertainment: ["Cinema & multiplex","OTT rentals","Concerts","Comedy shows","Theatre","Sports tickets","Amusement parks","Museum & galleries","Gaming","Board games","Books & comics","Music instruments","Art supplies","Photography","Hobby classes","Events & festivals"]
        case .medical: ["Doctor consultation","Specialist consultation","Dental","Eye care & glasses","Medicines & pharmacy","Diagnostic tests","Blood tests","Imaging","Hospital admission","Surgery","Physiotherapy","Mental healthcare","Vaccinations","Menstrual healthcare","Pregnancy & maternity","Medical devices","Ambulance","Health checkup","Ayurveda & homeopathy"]
        case .education: ["School fees","College fees","Tuition & coaching","JEE & NEET coaching","UPSC & competitive exams","Exam fees","Online courses","Certifications","Textbooks","Study material","Library fees","School transport","Coding courses","Interview preparation","Conference fees","Workshops","Professional training","Hostel fees"]
        case .fitness: ["Gym membership","Personal trainer","Yoga","Pilates","Swimming","Badminton","Cricket","Football","Tennis","Running events","Fitness equipment","Sports shoes","Sportswear","Sports coaching","Physio recovery"]
        case .housing: ["Monthly rent","Security deposit","Brokerage","Home loan EMI","Property registration","Stamp duty","Property tax","PG accommodation","Flat sharing","Moving & packers","Interior renovation","Painting","Plumbing","Electrical repairs","Pest control","Carpentry","Appliance repairs","Home maintenance"]
        case .household: ["Laundry detergent","Dishwashing","Floor cleaner","Toilet cleaner","Cleaning tools","Tissues & paper","Garbage bags","Water purifier","Cookware","Kitchen utensils","Bedsheets & towels","Furniture","Mattress","Curtains","Home appliances","Light bulbs","Batteries","Mosquito repellent","Gardening","Household consumables"]
        case .domesticHelp: ["Maid salary","Cook salary","Driver salary","Nanny salary","Housekeeping","Gardener","Security guard","Ironing service","Laundry service","Deep cleaning","Home salon","Appliance servicing","Delivery tips"]
        case .vehicle: ["Two-wheeler purchase","Car purchase","Vehicle EMI","Vehicle insurance","Servicing","Tyres","Battery","Engine oil","Spare parts","Car wash","PUC certificate","Road tax","Registration","Accessories","Dashcam","Roadside assistance"]
        case .insurance: ["Health insurance","Term life insurance","Life insurance","Motor insurance","Home insurance","Travel insurance","Personal accident insurance","Premium top-up","Insurance renewal"]
        case .taxes: ["Income tax","Advance tax","TDS adjustments","GST payment","Professional tax","Municipal tax","ITR filing fees","CA fees","PAN services","Aadhaar services","RTO fees","Government application fees","Court fees","Legal documentation"]
        case .finance: ["Bank fees","ATM fees","Credit card annual fee","Card interest","Loan interest","Personal loan EMI","Education loan EMI","BNPL instalments","Processing fee","Penalty & bounce fee","Forex markup","Demat charges","Brokerage charges","UPI merchant fees","Cash withdrawal review"]
        case .family: ["Parents support","Sibling support","Child allowance","Childcare","Daycare","Baby food","Diapers","Baby clothes","School supplies","Elder care","Family medical support","Domestic remittance","Family celebrations","Family shared expenses"]
        case .pets: ["Pet food","Vet consultation","Vaccines","Pet medicine","Grooming","Pet accessories","Boarding","Training","Litter & hygiene","Animal rescue support"]
        case .festivals: ["Diwali","Holi","Ganesh Chaturthi","Navratri & Dussehra","Durga Puja","Onam","Pongal & Makar Sankranti","Ugadi & Gudi Padwa","Raksha Bandhan","Eid","Christmas","Baisakhi","Janmashtami","Puja samagri","Temple offerings","Prasad","Pandit & rituals","Festive decorations","Fireworks","Religious donations"]
        case .gifts: ["Birthday gifts","Wedding gifts","Shagun & envelopes","Anniversary gifts","Housewarming","Baby shower","Return gifts","Corporate gifts","Flowers","Greeting cards","Gift wrapping","Wedding expenses","Engagement","Party decorations","Catering","Event photography"]
        case .charity: ["NGO donation","Temple donation","Zakat & sadaqah","Gurudwara seva","Crowdfunding","Animal welfare","Disaster relief","Education sponsorship","Community contribution","Blood donation camp"]
        case .work: ["Office meals","Work travel","Work equipment","Coworking","Professional software","Domain & hosting","Office stationery","Courier","Business registration","Accounting services","Client meetings","Freelance expenses","Reimbursable expenses","Uniform & workwear"]
        case .jewellery: ["Gold jewellery","Silver jewellery","Diamond jewellery","Imitation jewellery","Gold coins","Silver coins","Making charges","Jewellery repairs","Locker rent"]
        case .digitalServices: ["Mobile apps","App Store purchases","Google Play purchases","Domain renewals","Web hosting","VPN","Password manager","Online storage","Digital downloads","Printing & scanning","Cyber cafe","Courier & postage"]
        case .agriculture: ["Seeds & saplings","Soil & compost","Fertiliser","Garden tools","Nursery plants","Watering equipment","Farm supplies","Livestock feed","Farm labour","Irrigation"]
        case .miscServices: ["Legal consultation","CA consultation","Document notarisation","Photocopies","Passport photos","Locksmith","Shoe repair","Watch repair","Courier services","Local repair shop","Service tips"]
        case .other: ["Unclassified purchase","Cash expense","Unidentified merchant","Unknown payment","Refund review","Reimbursement review","Transfer review","One-off expense"]
        }
    }
    public static func suggestedDetail(for text: String) -> (category: SpendCategory, subcategory: String)? {
        let normalized = " " + text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: " ") + " "
        let rules: [(SpendCategory, String, [String])] = [
            (.medical, "Medicines & pharmacy", ["pharmacy","chemist","apollo pharmacy","tata 1mg","netmeds","medplus"]),
            (.medical, "Diagnostic tests", ["diagnostic","pathology","thyrocare","healthians"]),
            (.medical, "Doctor consultation", ["doctor consultation","doctor fees","clinic consultation"]),
            (.medical, "Dental", ["dentist","dental clinic"]),
            (.education, "JEE & NEET coaching", ["jee coaching","neet coaching"]),
            (.education, "UPSC & competitive exams", ["upsc","ssc exam","bank exam"]),
            (.education, "Exam fees", ["exam fee","exam fees"]),
            (.education, "Online courses", ["udemy","coursera","unacademy","online course"]),
            (.education, "School fees", ["school fee","school fees"]),
            (.bills, "Electricity", ["electricity","mseb","msedcl","bescom","tata power","adani electricity"]),
            (.bills, "LPG cylinder", ["lpg cylinder","indane","bharat gas","hp gas"]),
            (.bills, "Mobile prepaid", ["prepaid recharge","jio recharge","airtel recharge","vi recharge"]),
            (.bills, "Internet & broadband", ["broadband","jiofiber","airtel xstream"]),
            (.bills, "Society maintenance", ["society maintenance","maintenance society"]),
            (.housing, "Monthly rent", ["house rent","flat rent","monthly rent","rent"]),
            (.housing, "Security deposit", ["security deposit"]),
            (.housing, "Home loan EMI", ["home loan emi"]),
            (.transport, "FASTag & toll", ["fastag","toll plaza","toll"]),
            (.transport, "Auto rickshaw", ["auto rickshaw","autorickshaw"]),
            (.transport, "Rapido", ["rapido"]),
            (.transport, "Ola & Uber", ["ola cab","uber","ola ride"]),
            (.transport, "Metro", ["metro ticket","metro card"]),
            (.transport, "Petrol", ["petrol"]),
            (.transport, "Diesel", ["diesel"]),
            (.transport, "CNG", ["cng"]),
            (.travel, "IRCTC train tickets", ["irctc","railway ticket","train ticket"]),
            (.travel, "Tatkal booking", ["tatkal"]),
            (.travel, "Domestic flights", ["indigo flight","air india flight","flight ticket"]),
            (.travel, "Hotels", ["hotel booking","hotel stay","oyo room"]),
            (.vehicle, "PUC certificate", ["puc certificate","pollution certificate"]),
            (.vehicle, "Servicing", ["car service","bike service","vehicle service"]),
            (.insurance, "Health insurance", ["health insurance","mediclaim"]),
            (.insurance, "Term life insurance", ["term insurance","term life"]),
            (.taxes, "Income tax", ["income tax","advance tax"]),
            (.taxes, "ITR filing fees", ["itr filing","income tax return"]),
            (.finance, "Credit card annual fee", ["credit card annual fee","card annual fee"]),
            (.finance, "Demat charges", ["demat charges","demat fee"]),
            (.finance, "Personal loan EMI", ["personal loan emi"]),
            (.domesticHelp, "Maid salary", ["maid salary","maid payment","house help"]),
            (.domesticHelp, "Cook salary", ["cook salary","cook payment"]),
            (.domesticHelp, "Driver salary", ["driver salary"]),
            (.household, "Laundry detergent", ["laundry detergent","washing powder","surf excel","ariel detergent"]),
            (.household, "Dishwashing", ["dishwash","dishwashing","vim bar"]),
            (.household, "Floor cleaner", ["floor cleaner","lizol"]),
            (.household, "Water purifier", ["water purifier","aquaguard"]),
            (.festivals, "Ganesh Chaturthi", ["ganesh chaturthi","ganpati"]),
            (.festivals, "Puja samagri", ["puja samagri","pooja samagri","agarbatti","incense sticks","camphor"]),
            (.festivals, "Diwali", ["diwali","deepavali"]),
            (.festivals, "Raksha Bandhan", ["rakhi","raksha bandhan"]),
            (.gifts, "Shagun & envelopes", ["shagun","sagan envelope"]),
            (.gifts, "Wedding gifts", ["wedding gift"]),
            (.charity, "NGO donation", ["ngo donation","charity donation"]),
            (.pets, "Pet food", ["pet food","dog food","cat food","pedigree dog"]),
            (.family, "Diapers", ["diaper","diapers","pampers"]),
            (.family, "Baby food", ["baby food","cerelac"]),
            (.fitness, "Gym membership", ["gym membership","gym fees","cult fit"]),
            (.fitness, "Personal trainer", ["personal trainer"]),
            (.electronics, "Mobile phones", ["mobile phone","iphone","smartphone"]),
            (.electronics, "Laptop & Mac", ["macbook","laptop"]),
            (.electronics, "Chargers & cables", ["phone charger","usb cable","charging cable"]),
            (.subscriptions, "AI subscriptions", ["chatgpt plus","claude pro","gemini advanced"]),
            (.digitalServices, "Domain renewals", ["domain renewal","domain registration"]),
            (.work, "Coworking", ["coworking"]),
            (.jewellery, "Gold jewellery", ["gold jewellery","gold necklace","gold ring"]),
            (.clothing, "Sarees", ["saree","sari"]),
            (.clothing, "Kurtas & kurtis", ["kurta","kurti"]),
            (.clothing, "Lehengas", ["lehenga"]),
            (.clothing, "Tailoring & alterations", ["tailor","alteration"]),
            (.beauty, "Menstrual care", ["sanitary pad","tampon","menstrual cup"]),
            (.beauty, "Sunscreen", ["sunscreen","sunblock"]),
            (.beauty, "Serums & actives", ["face serum","vitamin c serum","niacinamide serum"]),
            (.supplements, "Whey & plant protein", ["whey protein","plant protein","protein powder"]),
            (.supplements, "Creatine", ["creatine"]),
            (.groceries, "Fresh fruits", ["persimmon","amarphal","avocado","mango","banana","papaya","guava","pomegranate","chikoo","sitaphal","jamun","litchi","orange","watermelon"]),
            (.groceries, "Leafy greens", ["palak","methi leaves","spinach","amaranth leaves"]),
            (.groceries, "Vegetables", ["lauki","bhindi","okra","tinda","karela","brinjal","baingan","sahjan","drumstick","broccoli","capsicum","cabbage"]),
            (.groceries, "Rice & millets", ["basmati rice","sona masoori","black rice","ragi","jowar","bajra","rice"]),
            (.groceries, "Atta & flour", ["atta","besan","maida","sooji","rava"]),
            (.groceries, "Dal & pulses", ["toor dal","moong dal","masoor dal","chana dal","urad dal","dal"]),
            (.groceries, "Dry beans & legumes", ["rajma","kabuli chana","black chana","soya chunks"]),
            (.groceries, "Milk", ["milk","doodh"]),
            (.groceries, "Curd & yogurt", ["curd","dahi","yogurt","yoghurt"]),
            (.groceries, "Eggs", ["egg","eggs"]),
            (.groceries, "Cooking oil & ghee", ["ghee","mustard oil","olive oil","groundnut oil"]),
            (.groceries, "Spices & masala", ["garam masala","jeera","haldi","hing","ajwain"]),
            (.groceries, "Snacks & namkeen", ["namkeen","bhujia","khakhra","chivda"]),
            (.groceries, "Papad & fryums", ["papad","fryums"]),
            (.groceries, "Pickles & chutneys", ["achar","pickle","chutney"]),
            (.foodDelivery, "Biryani & pulao", ["biryani","pulao"]),
            (.foodDelivery, "Street food & chaat", ["pani puri","vada pav","bhel puri","chaat"]),
            (.foodDelivery, "South Indian breakfast", ["idli","dosa","uttapam"]),
            (.foodDelivery, "Thali & mess", ["thali","mess fee"]),
            (.foodDelivery, "Tiffin service", ["tiffin service"]),
            (.foodDelivery, "Swiggy orders", ["swiggy"]),
            (.foodDelivery, "Zomato orders", ["zomato"]),
        ]
        for (category, subcategory, words) in rules {
            if words.contains(where: { normalized.contains(" " + $0 + " ") }) { return (category, subcategory) }
        }
        return nil
    }
}
