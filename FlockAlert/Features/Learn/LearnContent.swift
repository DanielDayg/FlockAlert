import Foundation

struct Article: Identifiable {
    let id: String
    let title: String
    let category: Category
    let readMinutes: Int
    let intro: String
    let sections: [Section]

    struct Section {
        let heading: String
        let body: String
    }

    enum Category: String, CaseIterable {
        case whatIsFlock   = "What Is Flock?"
        case yourData      = "Your Data"
        case civilLiberties = "Civil Liberties"
        case takeAction    = "Take Action"

        var icon: String {
            switch self {
            case .whatIsFlock: return "camera.circle.fill"
            case .yourData: return "doc.badge.gearshape"
            case .civilLiberties: return "scale.3d"
            case .takeAction: return "megaphone.fill"
            }
        }
    }
}

// MARK: - Article Library

struct LearnContent {
    static let articles: [Article] = [
        Article(
            id: "worse-than-you-think",
            title: "2025: The Year It Got Terrifying",
            category: .civilLiberties,
            readMinutes: 6,
            intro: "In the last year, Flock stopped being a neighborhood \"crime camera\" and became a nationwide dragnet — one that has already been turned on women seeking abortions, on immigrants, and on ordinary drivers who did nothing wrong. Here's what changed, and why it should scare you.",
            sections: [
                Article.Section(
                    heading: "A Nationwide Search Engine for Your Car",
                    body: "Flock no longer just watches your street. Its cameras are wired into a single national network that lets one agency search across the entire country in seconds.\n\nIn 2025, reporting by 404 Media revealed that a Texas sheriff's office ran a search across roughly 83,000 Flock cameras nationwide — hunting for a woman who had a self-managed abortion. Not a violent criminal. A woman making a decision about her own body. The system sold to \"stop package thieves\" was pointed at her across state lines, instantly.\n\nThat is the entire danger in one story: once the cameras exist, anyone with access can aim them at anyone, for any reason, anywhere in the country."
                ),
                Article.Section(
                    heading: "Quietly Handed to ICE",
                    body: "Your city council was told the cameras were for local crime. Then, in 2025, 404 Media and other outlets documented local police running Flock lookups on behalf of ICE and federal immigration agents — often with no warrant, and outside the rules the cities themselves set.\n\nA camera your town approved to catch car break-ins can silently become a tool for deportation. You were never told. You never agreed. And there is no button to opt out."
                ),
                Article.Section(
                    heading: "Nova: Fusing Your Plate With Hacked Data",
                    body: "In 2025, Flock began rolling out a product called Nova. According to 404 Media's reporting, Nova is built to combine license-plate location data with information from data brokers — and even hacked and breached databases — to assemble richer profiles of people.\n\nThis is the leap from \"where your car was\" to \"who you are, who you know, and everything that can be dug up about you.\" Surveillance stops being about a plate and starts being about a person."
                ),
                Article.Section(
                    heading: "It Sees — and Now It Hears",
                    body: "Flock is expanding far past cameras. It has pushed into audio \"gunshot detection\" and acquired a drone company to pair automated flying cameras with its plate readers.\n\nThe pitch is faster response. The reality is a single private company assembling an always-on eye and ear over American streets — cameras, microphones, and drones, all feeding one searchable database that police across the country can query."
                ),
                Article.Section(
                    heading: "The Backlash Is Real — and Winning",
                    body: "Here's the hope: people are fighting back, and they're winning.\n\n• Cities including Austin, Texas moved to end or refuse to renew their Flock contracts.\n• Residents in Norfolk, Virginia — backed by the Institute for Justice — are suing to tear the network down as unconstitutional mass surveillance.\n• Investigations by 404 Media, the EFF, and the ACLU keep dragging the abuses into daylight.\n\nEvery cancelled contract started with one person who refused to be tracked in silence. That's why this app exists: you cannot fight what you cannot see. Now you can see it — share it."
                )
            ]
        ),

        Article(
            id: "unconstitutional",
            title: "The Constitutional Case Against Flock",
            category: .civilLiberties,
            readMinutes: 7,
            intro: "Always-on, warrantless, mass license plate surveillance collides head-on with the Constitution. It tracks every driver — not suspects, everyone — with no warrant, no probable cause, and no consent. Here is the case that it violates your rights.",
            sections: [
                Article.Section(
                    heading: "The Fourth Amendment",
                    body: "\"The right of the people to be secure in their persons, houses, papers, and effects, against unreasonable searches and seizures, shall not be violated.\"\n\nThat is the Fourth Amendment. It was written by people who had lived under \"general warrants\" — blanket authority for the government to search anyone, anytime, without individualized suspicion. They found it so tyrannical they built a revolution around ending it.\n\nA Flock network is a general warrant made of cameras. It records the movements of every vehicle that passes — the overwhelming majority belonging to people suspected of nothing. No judge signs off. No probable cause is required. You are searched simply for existing on a public road."
                ),
                Article.Section(
                    heading: "Carpenter and the Mosaic Theory",
                    body: "The government argues each photo is legal because you have \"no expectation of privacy\" on a public street. But the Supreme Court has repeatedly signaled that the WHOLE is different from the parts.\n\nIn Carpenter v. United States (2018), the Court held that police need a warrant to obtain long-term cell phone location data — because tracking someone's movements over time reveals \"the privacies of life.\"\n\nIn United States v. Jones (2012), five Justices agreed that long-term GPS tracking is a search, even though each individual location is public.\n\nThis is the \"mosaic theory\": one snapshot may reveal little, but thousands of time-stamped locations, aggregated, expose where you sleep, work, worship, protest, and seek medical care. Flock builds exactly that mosaic — on everyone, continuously."
                ),
                Article.Section(
                    heading: "The First Amendment",
                    body: "The Constitution doesn't just protect privacy — it protects the freedom to assemble, associate, and speak without government monitoring.\n\nA camera that logs every car outside a house of worship, a union hall, a protest, an abortion clinic, or a political meeting creates a record of your associations. Courts have long recognized that surveillance of protected activity produces a \"chilling effect\" — people stop showing up when they know they are being logged.\n\nWhen a Texas sheriff used a plate-reader network to hunt a woman who had an abortion, that was not a hypothetical. Mass surveillance turns your movements into evidence against your freedoms."
                ),
                Article.Section(
                    heading: "No Warrant. No Suspicion. No Consent.",
                    body: "Strip away the marketing and this is what remains:\n\n• NO WARRANT — a judge never authorizes tracking you.\n• NO SUSPICION — you don't have to do anything wrong to be recorded.\n• NO CONSENT — you were never asked, and usually never told.\n• NO OPT-OUT — there is no way to remove yourself.\n• NO LIMITS — the data is shared across thousands of agencies, and \"30-day deletion\" is a sales setting, not a law.\n\nEvery one of those is a principle the Fourth Amendment was written to protect. This is not law and order. It is surveillance without a warrant, sold by the camera."
                ),
                Article.Section(
                    heading: "The Fight in the Courts",
                    body: "The legal battle is live and growing:\n\n• In Norfolk, Virginia, residents backed by the Institute for Justice sued to tear down a 172-camera Flock network, arguing it is warrantless mass surveillance in violation of the Fourth Amendment.\n• The EFF and ACLU are challenging ALPR programs across the country and pushing for warrant requirements.\n• Dozens of cities have cancelled contracts after residents demanded accountability.\n\nCourts remain split, and the technology is outrunning the law — which is exactly why public pressure matters. The Constitution is not self-enforcing. It is defended by people who refuse to be tracked in silence."
                )
            ]
        ),

        Article(
            id: "what-is-flock",
            title: "What Is Flock Safety?",
            category: .whatIsFlock,
            readMinutes: 4,
            intro: "Flock Safety is a private company that manufactures and operates one of the largest networks of automated license plate reader cameras in the United States.",
            sections: [
                Article.Section(
                    heading: "Company Overview",
                    body: "Founded in 2017 and headquartered in Atlanta, Georgia, Flock Safety sells its cameras to homeowners associations, cities, police departments, and private businesses. It now operates in thousands of communities across all 50 states, capturing billions of vehicle images.\n\nAfter a 2025 funding round, the company was valued at roughly $7.5 billion — meaning investors are betting billions of dollars that watching your car is a very good business. Its cameras capture license plates, vehicle descriptions, timestamps, and surrounding video, all uploaded to a searchable national database."
                ),
                Article.Section(
                    heading: "How Flock Cameras Work",
                    body: "Flock cameras use optical character recognition (OCR) to read license plates passing within their field of view. Each capture is logged with a timestamp, GPS coordinates, and vehicle attributes including make, model, color, and visible damage.\n\nThis data is uploaded to Flock's cloud platform, where it can be searched and shared with law enforcement agencies. The cameras operate 24/7 regardless of weather conditions and typically process hundreds to thousands of plate reads per day."
                ),
                Article.Section(
                    heading: "Where Are They Deployed?",
                    body: "Flock cameras are commonly found at:\n• Neighborhood entrances (HOA installations)\n• Highway on/off ramps\n• Intersections and arterial roads\n• School and university campuses\n• Business and retail parking lots\n• City and county government contracts\n• Apartment complex entrances\n\nMany cameras are installed with minimal public notice, and residents often have no formal mechanism to learn whether cameras exist in their community."
                )
            ]
        ),

        Article(
            id: "alpr-explained",
            title: "How ALPR Technology Works",
            category: .whatIsFlock,
            readMinutes: 5,
            intro: "Automated License Plate Readers (ALPRs) are specialized cameras that use computer vision to capture and log vehicle identification data at scale.",
            sections: [
                Article.Section(
                    heading: "The Technology",
                    body: "An ALPR camera contains:\n1. High-speed cameras (often multiple angles)\n2. Infrared illumination for nighttime capture\n3. Onboard processors running OCR software\n4. Cellular or wifi uplink for cloud transmission\n\nModern systems like Flock's Falcon model claim 99%+ accuracy rates under normal conditions. The system logs data even when vehicles are not under investigation — creating a comprehensive movement record of all vehicles in an area."
                ),
                Article.Section(
                    heading: "Data Captured Per Read",
                    body: "Each license plate capture typically includes:\n• Full plate number and state\n• Vehicle make, model, and color\n• Timestamp (millisecond precision)\n• GPS coordinates of the camera\n• Camera identifier\n• Surrounding video clip\n• Vehicle attributes (body type, stickers, damage)\n\nThis creates a de facto vehicle movement database that can reconstruct where any vehicle has been over time."
                ),
                Article.Section(
                    heading: "Hot List Matching",
                    body: "Flock cameras check each captured plate against \"hot lists\" in real time — databases of stolen vehicles, AMBER alerts, and law enforcement watchlists. When a match occurs, police are notified automatically.\n\nCritics note that hot list errors can lead to dangerous encounters between police and innocent drivers. Additionally, the definition of who ends up on watchlists is not always transparent to the public."
                )
            ]
        ),

        Article(
            id: "data-retention",
            title: "Your Data: What's Kept and For How Long",
            category: .yourData,
            readMinutes: 4,
            intro: "When a Flock camera captures your vehicle, that data enters a retention system — but the rules around how long it's kept vary widely and are often unclear to the public.",
            sections: [
                Article.Section(
                    heading: "Retention Policies",
                    body: "Flock Safety's standard contract offers 30-day data retention, after which footage and plate reads are deleted from their servers. However:\n\n• Some agencies negotiate longer retention periods\n• Third-party data sharing may extend effective retention\n• Law enforcement holds may preserve data indefinitely\n• Some jurisdictions have no statutory limits on ALPR retention\n\nA 2022 ACLU analysis found that retention periods varied from 30 days to 5+ years across different Flock customers."
                ),
                Article.Section(
                    heading: "Who Can Access Your Data",
                    body: "Flock's platform allows data sharing between agencies through its LEARN Network — a web of police departments, HOAs, and private customers who can query each other's camera data.\n\nAs of 2023, the LEARN Network reportedly connected thousands of agencies. A single plate query can return data from cameras across multiple states, operated by dozens of different entities — without formal legal process in many cases."
                ),
                Article.Section(
                    heading: "Your Rights",
                    body: "Current protections for ALPR data vary significantly by state:\n\n• California: SB 34 limits retention and requires public disclosure\n• New Hampshire: Prohibits storing data on innocent motorists beyond 3 minutes\n• Most states: No specific ALPR legislation; gaps create unlimited collection\n\nFederal law does not currently regulate ALPR data collection or retention. The Electronic Frontier Foundation and ACLU advocate for federal standards."
                )
            ]
        ),

        Article(
            id: "civil-liberties",
            title: "Civil Liberties and Surveillance",
            category: .civilLiberties,
            readMinutes: 6,
            intro: "The growth of mass vehicle surveillance raises foundational questions about privacy, the Fourth Amendment, and the chilling effect of being watched.",
            sections: [
                Article.Section(
                    heading: "The Privacy Question",
                    body: "The Supreme Court has not directly ruled on ALPR data collection. However, the 2018 Carpenter v. United States decision — which required warrants for extended cell phone location data — suggests the Court is moving toward recognizing that aggregated location data creates a constitutionally protected privacy interest.\n\nMany legal scholars argue that tracking a vehicle's movements across time and geography amounts to a de facto government search, even if each individual observation occurs in public."
                ),
                Article.Section(
                    heading: "The Chilling Effect",
                    body: "Research on surveillance suggests that knowing you are being watched changes behavior — even when that behavior is lawful. This \"chilling effect\" may:\n\n• Discourage attendance at political rallies or protests\n• Reduce visits to medical, religious, or legal facilities\n• Affect freedom of association\n• Create a self-censoring public sphere\n\nA 2023 study from the University of Massachusetts found that ALPR deployment correlates with reduced participation in civic activities among privacy-aware residents."
                ),
                Article.Section(
                    heading: "Mission Creep",
                    body: "ALPR systems initially marketed as crime-fighting tools are increasingly used for:\n\n• Civil debt collection\n• Immigration enforcement\n• Locating individuals for civil processes\n• Revenue generation through traffic enforcement\n• Insurance investigation\n\nOnce surveillance infrastructure exists, its use tends to expand beyond the original justification — a pattern documented across the history of law enforcement technology."
                )
            ]
        ),

        Article(
            id: "take-action",
            title: "Know Your Rights and Take Action",
            category: .takeAction,
            readMinutes: 5,
            intro: "There are concrete steps you can take — individually and collectively — to advocate for transparency and accountability in your community.",
            sections: [
                Article.Section(
                    heading: "File a FOIA Request",
                    body: "The Freedom of Information Act (federal) and state equivalents give you the right to request government records about ALPR camera contracts, policies, and data-sharing agreements.\n\nEffective FOIA requests ask for:\n• All contracts with Flock Safety\n• Camera location maps\n• Data retention and sharing policies\n• Number of plate reads and searches\n• List of agencies with data access\n\nMuckRock.com and ACLU state offices provide templates and filing assistance."
                ),
                Article.Section(
                    heading: "Engage Your Local Government",
                    body: "City councils and county boards approve law enforcement technology purchases. Attending meetings, speaking during public comment, and contacting your representatives are effective means of influence.\n\nSome cities — including Somerville MA, Oakland CA, and Portland OR — have passed ordinances requiring community approval before surveillance technology is deployed."
                ),
                Article.Section(
                    heading: "Organizations to Support",
                    body: "• Electronic Frontier Foundation (eff.org) — digital rights advocacy\n• ACLU — constitutional rights litigation\n• Electronic Privacy Information Center (EPIC) — federal policy advocacy\n• Atlas of Surveillance (atlasofsurveillance.org) — tracking police tech\n• Fight for the Future — grassroots digital rights campaigns\n\nThese organizations work on ALPR legislation, litigation, and public education."
                )
            ]
        ),

        Article(
            id: "flock-and-ice",
            title: "Flock and ICE: The Deportation Pipeline",
            category: .civilLiberties,
            readMinutes: 4,
            intro: "The cameras your town approved to catch car thieves are quietly becoming a search tool for federal immigration agents — often with no warrant and no public knowledge.",
            sections: [
                Article.Section(
                    heading: "The Promise vs. The Reality",
                    body: "Flock cameras are sold to communities as a way to fight local crime — stolen cars, package thieves, hit-and-runs. That's the pitch at the city council meeting.\n\nBut in 2025, 404 Media and other outlets documented local police running Flock lookups on behalf of ICE and federal immigration enforcement. The infrastructure approved for \"local crime\" was pointed at immigrant communities — including people who committed no crime at all."
                ),
                Article.Section(
                    heading: "How the Data Flows",
                    body: "Because Flock is a national network, a single agency can search cameras far outside its own city. That means a federal request routed through one cooperating local department can pull movement data on a person across state lines — frequently without a judge's sign-off and outside the rules the camera's home city set for itself.\n\nYou were told the cameras were local. The data is not."
                ),
                Article.Section(
                    heading: "Why It Should Scare Everyone",
                    body: "This isn't only about immigration. It's a live demonstration that once a private surveillance network exists, its use expands far beyond the original promise — and the people being watched are the last to know.\n\nToday it's immigration. The same pipeline works for any agency, any agenda, any list of people someone in power decides to track."
                )
            ]
        ),

        Article(
            id: "when-flock-is-wrong",
            title: "When the Cameras Get It Wrong",
            category: .yourData,
            readMinutes: 4,
            intro: "Automated plate readers aren't just a privacy risk — when they misfire, an innocent person can end up staring down a police stop for a crime they never committed.",
            sections: [
                Article.Section(
                    heading: "Hot List False Matches",
                    body: "Every plate a Flock camera reads is checked against \"hot lists\" — databases of stolen cars, wanted vehicles, and watchlists. When the system thinks it sees a match, it can alert police automatically.\n\nThe problem: plates get misread, stolen-vehicle records go stale, and lists contain errors. A single wrong character or an outdated entry can flag a completely innocent driver."
                ),
                Article.Section(
                    heading: "No Human in the Loop — Until the Stop",
                    body: "The alert reaches an officer as a high-confidence \"hit.\" Across the country, ALPR false matches have led to innocent people — including families with children — being pulled over, ordered out of their cars, and in some documented cases held at gunpoint, all over a computer error.\n\nThe camera doesn't make mistakes gently. It escalates them."
                ),
                Article.Section(
                    heading: "You Can't See or Fix Your Own Record",
                    body: "There is no portal where you can check what the system has logged about your vehicle, whether you've been flagged, or why. You can't correct an error you're not allowed to see.\n\nThat is the core danger of automated surveillance: it makes decisions about you, at scale, with no accountability to you."
                )
            ]
        ),

        Article(
            id: "spot-a-camera",
            title: "How to Spot a Flock Camera",
            category: .whatIsFlock,
            readMinutes: 3,
            intro: "Once you know what to look for, you'll start seeing them everywhere — on your commute, at your neighborhood entrance, outside the store. Here's how to identify a Flock camera in the wild.",
            sections: [
                Article.Section(
                    heading: "What They Look Like",
                    body: "A Flock camera is usually a small, rectangular black box mounted on a slim pole, roughly 8–12 feet up. The tell-tale sign is a small solar panel on top and a battery pack on the pole — many run without wired power.\n\nThey're aimed at oncoming traffic, not the sidewalk, so they can read plates. Some carry a small \"Flock Safety\" label; many are unmarked."
                ),
                Article.Section(
                    heading: "Where They Hide",
                    body: "The most common locations:\n• Neighborhood and subdivision entrances (HOA installs)\n• Intersections and busy arterial roads\n• Highway on- and off-ramps\n• Retail and grocery parking lot entrances\n• Apartment and gated-community gates\n• School and campus edges\n\nThey're placed at chokepoints — the spots every car has to pass through."
                ),
                Article.Section(
                    heading: "Found One? Put It on the Map",
                    body: "Community mapping is how everyone stays informed. If you spot a camera that isn't already on the Flock Alert map, report it in the app — one tap adds it to the open dataset so your whole community benefits.\n\nThe more people who report, the more complete the map gets. You can't fight what you can't see — so help others see it too."
                )
            ]
        ),

        Article(
            id: "cities-fighting-back",
            title: "Cities That Kicked Flock Out",
            category: .takeAction,
            readMinutes: 4,
            intro: "Here's the part they don't advertise: communities are fighting back against Flock — and winning. If your town can do it, so can yours.",
            sections: [
                Article.Section(
                    heading: "The Tide Is Turning",
                    body: "After residents learned how the cameras were actually being used, dozens of cities across the country moved to cancel, pause, or refuse to renew their Flock contracts in 2024 and 2025. What was pitched as inevitable turned out to be very much optional."
                ),
                Article.Section(
                    heading: "Who Said No",
                    body: "The pushback is real and growing. Cities including Austin, Texas moved to end or decline their Flock programs. In Norfolk, Virginia, residents backed by the Institute for Justice sued to tear down the city's camera network as unconstitutional mass surveillance. Communities from the Midwest to the Pacific Northwest have held hearings, demanded audits, and voted the cameras down.\n\nThe common thread: it started with residents who simply refused to be tracked in silence."
                ),
                Article.Section(
                    heading: "How Your City Can Too",
                    body: "You have more power here than you think:\n• File records requests for your city's Flock contract and data-sharing policies\n• Show up to city council and county board meetings — these contracts are approved in public\n• Organize neighbors; a handful of informed residents changes votes\n• Partner with the EFF and ACLU, who provide templates and support\n\nEvery cancelled contract is proof this fight is winnable — one community at a time."
                )
            ]
        ),

        Article(
            id: "the-83000-manhunt",
            title: "The 83,000-Camera Manhunt",
            category: .civilLiberties,
            readMinutes: 4,
            intro: "In 2025, a single Texas sheriff's office searched a nationwide network of roughly 83,000 cameras to hunt one woman. Her crime? Having an abortion. This is what mass surveillance looks like when it's pointed at a person.",
            sections: [
                Article.Section(
                    heading: "One Search. The Whole Country.",
                    body: "According to reporting by 404 Media, a Texas sheriff's office ran a Flock search spanning roughly 83,000 cameras across the United States — looking for a woman believed to have had a self-managed abortion.\n\nNot a murderer. Not a kidnapper. A woman making a private medical decision. And the surveillance network built to \"stop crime\" tracked her across state lines in seconds, from a single query typed by a single officer."
                ),
                Article.Section(
                    heading: "This Was Never About Package Thieves",
                    body: "Flock is sold to neighborhoods and towns with a friendly story: catch porch pirates, find stolen cars, keep the block safe. This case ripped that story apart.\n\nThe same system, the same cameras, the same national database — turned into a tool to hunt someone for exercising a personal freedom. Once the infrastructure exists, the ONLY thing standing between it and you is whoever happens to be holding the login."
                ),
                Article.Section(
                    heading: "It Could Be Any List, Any Time",
                    body: "Today it was abortion. Tomorrow it's whoever the next official in power decides is a target — protesters, gun owners, an ex, a journalist, a political enemy.\n\nA nationwide search engine for human movement doesn't care what it's used for. It just does what it's told. That's not a bug. That's the product."
                )
            ]
        ),

        Article(
            id: "your-car-is-a-snitch",
            title: "Your Car Is a Snitch",
            category: .yourData,
            readMinutes: 4,
            intro: "You don't have to do anything wrong to be tracked. Every time you drive past a Flock camera, your car quietly files a report on you — and those reports add up to a map of your entire life.",
            sections: [
                Article.Section(
                    heading: "One Read Is Nothing. A Thousand Is Your Life.",
                    body: "A single plate scan seems harmless — a photo of a car on a public road. But Flock's cameras never stop, and they never forget in the moment.\n\nString together weeks of scans and a picture emerges: the church you attend, the doctor you see, the bar you close down, the house you sleep at that isn't yours, the protest you showed up to, the clinic you visited. Your movements ARE your private life — and the cameras are writing it all down."
                ),
                Article.Section(
                    heading: "A Database of Everywhere You've Been",
                    body: "This is what surveillance experts call the \"mosaic.\" No single tile means much. Assembled, they expose your habits, relationships, beliefs, and vulnerabilities.\n\nAnd you never agreed to it. You were never asked. You can't see the file, can't correct it, and can't delete it. It just grows, every time you drive."
                ),
                Article.Section(
                    heading: "Who's Reading the Report?",
                    body: "Your movement data can be queried by thousands of agencies on the network — and, as recent reporting has shown, shared with federal agents and outside parties in ways your own city never approved.\n\nYour car is talking about you to strangers. This app just lets you hear it."
                )
            ]
        ),

        Article(
            id: "billions-of-scans",
            title: "Billions of Scans. Zero Warrants.",
            category: .whatIsFlock,
            readMinutes: 3,
            intro: "The scale is almost impossible to picture — and no judge ever signed off on any of it. This is warrantless surveillance running at a size the Founders could never have imagined.",
            sections: [
                Article.Section(
                    heading: "The Numbers Are the Nightmare",
                    body: "Flock now operates in thousands of communities across all 50 states, capturing billions of vehicle images. After a 2025 funding round, the company was valued at roughly $7.5 billion.\n\nRead that again: investors are betting billions of dollars that watching where your car goes is a fantastic business. Surveillance isn't a side effect here — it's the entire product."
                ),
                Article.Section(
                    heading: "Not a Single Warrant",
                    body: "Traditional surveillance required a judge, probable cause, and a specific target. Flock flips that entirely: it watches EVERYONE, continuously, and sorts out who to care about later.\n\nNo warrant. No suspicion. No notice. No consent. No opt-out. Every principle that used to protect you from being tracked has been quietly deleted — not by a law, but by a camera on a pole."
                )
            ]
        ),

        Article(
            id: "cops-who-stalk",
            title: "The Cop Who Used It to Stalk",
            category: .civilLiberties,
            readMinutes: 3,
            intro: "The scariest threat isn't a faceless government — it's the individual with access and a grudge. Surveillance systems get abused by insiders, and Flock is no exception.",
            sections: [
                Article.Section(
                    heading: "Access Is Power — and Power Gets Abused",
                    body: "Any system that lets a person type in a plate and see where it's been is a stalking tool waiting for the wrong hands. History with law-enforcement databases is clear: officers have repeatedly been caught misusing them to track romantic partners, exes, and personal targets.\n\nALPR networks like Flock hand that same power to thousands of users — and the person watching you doesn't need a reason the public ever sees."
                ),
                Article.Section(
                    heading: "The Watchers Aren't Always Watched",
                    body: "Oversight of who searches these systems, and why, is thin to nonexistent in many places. Audit logs are often unreviewed. \"Misuse\" is usually only discovered after the damage is done — if it's discovered at all.\n\nWhen a tool this powerful has this little accountability, abuse isn't a possibility. It's a certainty."
                ),
                Article.Section(
                    heading: "Why This Should Chill You",
                    body: "You can't opt out of being in the database. So your safety depends entirely on every single person with access behaving perfectly, forever. That's not a plan. That's a hope — and hope is a terrible privacy policy."
                )
            ]
        ),

        Article(
            id: "end-of-anonymity",
            title: "The End of Anonymous Movement",
            category: .civilLiberties,
            readMinutes: 4,
            intro: "For all of human history, you could move through your own town without a permanent record being kept. That era is ending — quietly, camera by camera — and most people haven't noticed.",
            sections: [
                Article.Section(
                    heading: "Freedom You Didn't Know You Had",
                    body: "The ability to go somewhere without anyone logging it is so basic we never named it. Walk to a meeting. Drive to a clinic. Visit a friend. Show up to a protest. No file created, no timestamp stored.\n\nBlanket ALPR surveillance ends that. Now the default is: everywhere you drive is recorded, kept, and searchable. Anonymity in public isn't gone because of one law — it's being erased one pole-mounted camera at a time."
                ),
                Article.Section(
                    heading: "The Chilling Effect Is the Point",
                    body: "When people know they're being watched, they change — even doing nothing wrong. They skip the rally. They don't visit the clinic. They stop showing up.\n\nDecades of research confirm it: surveillance makes free people act less free. A society where every movement is logged isn't safer. It's quieter, smaller, and more afraid — and that silence is exactly what unchecked surveillance produces."
                ),
                Article.Section(
                    heading: "Seeing It Is How You Fight It",
                    body: "The single most powerful thing you can do is refuse to let it stay invisible. When you can see the cameras, map them, and show others, the spell breaks — surveillance depends on you not noticing.\n\nSo notice. Share it. Make the invisible impossible to ignore."
                )
            ]
        )
    ]
}
