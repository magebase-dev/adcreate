export const navLinks = [
  { label: "Product Tour", href: "/product-tour" },
  { label: "Pricing", href: "/pricing" },
  { label: "Blog", href: "/blog" },
  { label: "Micro Tools", href: "/micro-tools" },
];

export const footerColumns = [
  {
    title: "Product",
    links: [
      { label: "Landing", href: "/" },
      { label: "Pricing", href: "/pricing" },
      { label: "Product Tour", href: "/product-tour" },
      { label: "AI Writer", href: "/ai-writer" },
    ],
  },
  {
    title: "Use Cases",
    links: [
      { label: "Auto Blogging", href: "/auto-blogging" },
      { label: "YouTube to Blog", href: "/youtube-to-blog-post" },
      { label: "AI Search Visibility", href: "/ai-search-visibility" },
      { label: "WordPress", href: "/wordpress" },
    ],
  },
  {
    title: "Resources",
    links: [
      { label: "Blog", href: "/blog" },
      { label: "Micro Tools", href: "/micro-tools" },
      { label: "ChatGPT vs AutoPublish AI", href: "/chatgpt-vs-autopublishai" },
      { label: "Onboarding", href: "/onboarding" },
    ],
  },
  {
    title: "Legal",
    links: [
      { label: "Privacy Policy", href: "/privacy-policy" },
      { label: "Terms of Use", href: "/term-of-use" },
      { label: "Sign In", href: "/auth" },
    ],
  },
];

const workflowSteps = [
  {
    step: "01",
    title: "Research",
    body: "Pull keyword clusters, search intent, and source material into one place.",
  },
  {
    step: "02",
    title: "Brief",
    body: "Turn the signal into an outline, angle, and internal link plan.",
  },
  {
    step: "03",
    title: "Draft",
    body: "Generate the first pass with your brand voice and target length.",
  },
  {
    step: "04",
    title: "Optimize",
    body: "Tune entities, headings, metadata, and snippet-ready sections.",
  },
  {
    step: "05",
    title: "Review",
    body: "Keep human approval in the loop before anything ships.",
  },
  {
    step: "06",
    title: "Publish",
    body: "Send the finished article to WordPress, Shopify, or your CMS.",
  },
];

const pricingPlans = [
  {
    name: "Free",
    price: "$0 / month",
    note: "1 subdomain site · 5 AI posts",
    featured: false,
    features: [
      "1 managed blog (subdomain only)",
      "5 AI posts per month",
      "Basic themes (platform branding)",
      "1 seat",
      "Xiaomi / Mimo-v2-flash only",
      "Manual publish",
    ],
  },
  {
    name: "Starter",
    price: "$49 / month",
    note: "1 custom domain · 1 seat · 50 AI posts",
    featured: false,
    features: [
      "1 custom domain site",
      "50 AI posts per month",
      "Standard themes",
      "1 seat",
      "Minimax / M2.7 only",
    ],
  },
  {
    name: "Pro",
    price: "$99 / month",
    note: "1 custom domain · 1 seat · 100 AI posts · +$30/site",
    featured: true,
    features: [
      "1 custom-domain site",
      "$30/site adds 100 AI posts",
      "100 AI posts per month",
      "All content themes",
      "GPT-5.4, GPT-5.3 Codex, Claude Sonnet 4.6, Gemini 3.1 Pro Preview",
      "1 seat",
    ],
  },
  {
    name: "Scale",
    price: "$399 / month",
    note: "10 custom domains · 20 seats · unlimited AI posts · +$25/site",
    featured: false,
    features: [
      "10 custom-domain sites",
      "$25/site adds 100 AI posts + 2 seats",
      "Unlimited AI posts",
      "All content themes",
      "All frontier models except Opus",
      "20 seats included",
      "Bulk publish & scheduling",
      "White-label branding",
      "Priority publishing infra",
    ],
  },
];

const faqItems = [
  {
    question: "Can we keep human review?",
    answer:
      "Yes. You can pause at any step, edit the draft, and approve before publish.",
  },
  {
    question: "How does per-site pricing work?",
    answer:
      "Free and Starter include one site. Pro starts with one site and adds more for $30/site. Scale starts with 10 sites and extra sites are $25 each, with every Scale add-on adding 100 AI posts and +2 seats.",
  },
  {
    question: "Can I publish to WordPress or Shopify?",
    answer:
      "Yes — WordPress, Shopify, and Ghost are supported as publish destinations. Your primary blog runs on our managed platform, CMS connectors are an optional export layer.",
  },
  {
    question: "How many sites can I manage?",
    answer:
      "Free and Starter include one site. Pro includes one site and adds more for $30/mo each. Scale includes 10 sites and 20 seats, then extra sites are $25/mo each with +100 AI posts and +2 seats.",
  },
];

const comparisonRows = [
  {
    label: "Research",
    autopublish:
      "Signals, keyword clusters, and brief generation are part of the workflow.",
    chatgpt: "You prompt manually and assemble the context yourself.",
  },
  {
    label: "Publishing",
    autopublish: "The system can schedule, route, and publish into your CMS.",
    chatgpt:
      "It stops at a text response unless you build everything around it.",
  },
  {
    label: "Monitoring",
    autopublish:
      "Search Console and AI visibility stay tied to the content loop.",
    chatgpt: "Monitoring lives in separate tools and spreadsheets.",
  },
  {
    label: "Workflow",
    autopublish:
      "Research -> brief -> draft -> optimize -> review -> publish -> monitor.",
    chatgpt:
      "A single conversation with no durable operating system behind it.",
  },
];

const blogArticles = [
  {
    category: "Strategy",
    title: "The content engine that replaces the spreadsheet",
    body: "How to move from manual planning to a repeatable publishing loop.",
    meta: "8 min read",
  },
  {
    category: "SEO",
    title: "What AI visibility means for content teams",
    body: "A practical way to track citations, entities, and answer-engine mentions.",
    meta: "6 min read",
  },
  {
    category: "Automation",
    title: "From YouTube transcript to publish-ready article",
    body: "A walkthrough of the conversion workflow for video-heavy teams.",
    meta: "5 min read",
  },
  {
    category: "Operations",
    title: "How to keep quality high while publishing more",
    body: "Human review, reusable briefs, and the right guardrails.",
    meta: "7 min read",
  },
];

const toolCards = [
  {
    title: "Title Score",
    body: "Check whether a headline is clear, specific, and intent aligned.",
    meta: "SEO",
  },
  {
    title: "Meta Description",
    body: "Draft snippets that support the click, not just the keyword.",
    meta: "Optimization",
  },
  {
    title: "Entity Map",
    body: "Reveal the concepts and terms that should appear in the brief.",
    meta: "Research",
  },
  {
    title: "Internal Links",
    body: "Suggest where the article should connect to the rest of the site.",
    meta: "Publishing",
  },
  {
    title: "Snippet Check",
    body: "Identify the answer box opportunities before you write the draft.",
    meta: "Visibility",
  },
  {
    title: "Publish Ready",
    body: "Quickly validate the article before it goes to the CMS.",
    meta: "QA",
  },
];

const testimonials = [
  {
    quote:
      "We replaced three handoffs with one system and started shipping every week.",
    author: "Lina Ortiz",
    role: "Content Lead",
  },
  {
    quote:
      "The briefs are better than our old process, and the publish step finally feels reliable.",
    author: "Mason Lee",
    role: "SEO Manager",
  },
  {
    quote:
      "It behaves like an operations layer, not just another writing assistant.",
    author: "Ava Patel",
    role: "Founder",
  },
];

const legalSections = [
  {
    title: "What we collect",
    body: "Account details, workspace metadata, and the content you choose to process through the platform.",
  },
  {
    title: "How we use it",
    body: "To run the product, power publishing workflows, and deliver support or billing communications.",
  },
  {
    title: "How long we keep it",
    body: "We keep operational data only as long as needed to support the workspace and legal obligations.",
  },
  {
    title: "Your controls",
    body: "You can manage sites, access, and integrations from the workspace settings and remove data when needed.",
  },
];

const authBullets = [
  {
    title: "One workspace",
    body: "Keep every site, brief, and publish queue in one account.",
  },
  {
    title: "One review step",
    body: "Approve the output before it moves into the CMS.",
  },
  {
    title: "One billing model",
    body: "Credits map directly to USD, so usage stays transparent.",
  },
];

const onboardingSteps = [
  {
    step: "01",
    title: "Create the workspace",
    body: "Set the brand, locale, and billing context for the account.",
  },
  {
    step: "02",
    title: "Add a client site",
    body: "Set up your first managed blog with a custom domain, theme, and auto-publish settings.",
  },
  {
    step: "03",
    title: "Set the voice",
    body: "Capture the tone, format, and content rules you want the system to follow.",
  },
  {
    step: "04",
    title: "Run the first workflow",
    body: "Generate a brief, review the draft, and publish the first article.",
  },
];

export const publicPages = {
  landing: {
    template: "landing",
    hero: {
      eyebrow: "Agency-scale managed blogs",
      title: "Managed client blogs that publish on autopilot.",
      body: "One dashboard runs research, brief, draft, optimize, review, publish, monitor, and iterate for every client site you manage.",
      primary: { label: "Start your first site →", href: "/auth" },
      secondary: { label: "See the workflow", href: "/product-tour" },
      note: "Price per site. Profit per client.",
    },
    visual: {
      kind: "app-preview",
      imageSrc: "/images/app-preview.svg",
      imageAlt:
        "AutoPublish AI dashboard showing keyword research, article drafts, and publish queue",
    },
    blocks: [
      {
        type: "feature-grid",
        eyebrow: "Autonomous publishing",
        title: "Your blog runs itself.",
        items: [
          {
            icon: "✦",
            eyebrow: "Zero effort",
            title: "Zero effort publishing",
            body: "AutoPublish AI writes, optimizes, and schedules articles to your blog every day — fully hands-free.",
          },
          {
            icon: "↗",
            eyebrow: "Traffic",
            title: "Self-growing traffic",
            body: "Our AI constantly finds and targets high-ROI keywords your competitors have missed.",
          },
          {
            icon: "⬡",
            eyebrow: "Hosting",
            title: "Managed blogs for every client",
            body: "Every site gets a fully managed, auto-publishing blog. Connect a custom domain and you're live in minutes.",
          },
        ],
      },
      {
        type: "comparison-split",
        eyebrow: "The AutoPublish AI difference",
        title: "From zero to a self-growing content site — in minutes.",
        old_title: "The old way",
        new_title: "The AutoPublish AI way",
        old_items: [
          "Hiring writers & editors",
          "Manual keyword research",
          "Slow, sporadic content calendar",
          "Manual WordPress publishing",
          "No ranking or AI visibility",
        ],
        new_items: [
          "AI writes 2,000-word articles daily",
          "AI finds untapped keyword opportunities",
          "Auto-publishing on autopilot",
          "Managed hosting per client site",
          "Full search & AI visibility reports",
        ],
      },
      {
        type: "managed-site",
        eyebrow: "Fully managed",
        title: "Not a writing tool. A fully managed content site.",
        items: [
          {
            title: "AI-Powered Research",
            body: "Automatically discovers high-ROI keywords your competitors haven't found yet.",
          },
          {
            title: "Expert-Level Articles",
            body: "Produces thorough, well-structured 2,000-word articles using the latest GPT-4 models.",
          },
          {
            title: "Managed Blog Publishing",
            body: "Every client site gets its own auto-publishing managed blog. No server config, no copy-paste, no manual deploys.",
          },
          {
            title: "Ranking & Visibility Reports",
            body: "Tracks every article's position, traffic, and AI citation visibility in one dashboard.",
          },
        ],
      },
      {
        type: "pain-points",
        eyebrow: "Reality check",
        title: "You're blogging in 2019. Your competitors are in 2026.",
        items: [
          {
            icon: "⏰",
            title: "Content takes too long",
            body: "Writing, editing, and publishing one article takes your team 8+ hours per post.",
          },
          {
            icon: "📉",
            title: "Traffic is flatlined",
            body: "You're publishing once a month and watching competitors publish daily and rank higher.",
          },
          {
            icon: "🔍",
            title: "Invisible to AI search",
            body: "ChatGPT, Perplexity, and AI Overviews never cite your content — costing you the fastest-growing traffic source.",
          },
        ],
      },
      {
        type: "timeline",
        eyebrow: "How it works",
        title: "From keyword to top-10 rank in under 4 minutes.",
        items: [
          {
            step: "01",
            title: "Keyword Research",
            body: "AI scans 10,000+ keywords and identifies the best ranking opportunities for your niche.",
          },
          {
            step: "02",
            title: "AI Drafts Article",
            body: "GPT-4 writes a thorough 2,000-word article optimized for search intent.",
          },
          {
            step: "03",
            title: "You Review (Optional)",
            body: "Read, edit, or auto-approve the article — full control stays with you.",
          },
          {
            step: "04",
            title: "Auto-Publish",
            body: "AutoPublish AI pushes the article to your CMS, adds schema markup, and starts tracking ranking.",
          },
        ],
      },
      {
        type: "feature-grid",
        eyebrow: "Full-stack SEO",
        title: "Built for SEO teams who play to win organic traffic.",
        body: "Every feature in AutoPublish AI is designed to grow your search presence, not just fill a content calendar.",
        items: [
          {
            eyebrow: "Research",
            title: "Keyword Clustering",
            body: "Groups related keywords by intent to maximize topical authority from day one.",
          },
          {
            eyebrow: "Content",
            title: "Long-form AI Writer",
            body: "Generates 2,000-word SEO articles with proper structure, headers, and internal links.",
          },
          {
            eyebrow: "Automation",
            title: "Auto-Blogging Engine",
            body: "Sets up a recurring content loop that publishes articles on your schedule, automatically.",
          },
          {
            eyebrow: "Multi-Site",
            title: "Multi-Site Manager",
            body: "Manage dozens of client blogs from one dashboard. Each site has isolated content, themes, and analytics.",
          },
          {
            eyebrow: "Visibility",
            title: "AI Search Monitoring",
            body: "Tracks citations in ChatGPT, Perplexity, and AI Overviews so you know where you rank in AI.",
          },
          {
            eyebrow: "Analytics",
            title: "Google Search Console",
            body: "Connects GSC data to your content workflow to identify what to update and optimize next.",
          },
        ],
      },
      {
        type: "quote-grid",
        eyebrow: "Social proof",
        title: "The teams who stop writing are winning the most.",
        items: testimonials,
      },
      {
        type: "pricing-grid",
        eyebrow: "Pricing",
        title: "Simple, transparent pricing.",
        body: "Start free and scale when you're seeing results.",
        items: pricingPlans,
      },
      {
        type: "faq",
        eyebrow: "Questions",
        title: "What people ask before starting.",
        body: "The workflow is opinionated, but it keeps your approval step and CMS ownership intact.",
        items: faqItems,
      },
      {
        type: "cta-lime",
        eyebrow: "STOP WRITING. START RANKING.",
        title:
          "Your competitors are publishing 30 articles this month. Will you?",
        note: "Join 14,200+ businesses that tripled their traffic in 90 days with AutoPublish AI.",
        primary: { label: "Start Writing for Free →", href: "/auth" },
      },
    ],
  },
  pricing: {
    template: "pricing",
    hero: {
      eyebrow: "Pricing",
      title: "Price per site. Profit per client.",
      body: "Start with one managed site, unlock frontier models on Pro, or jump straight to ten-site Scale capacity when the client roster grows.",
      primary: { label: "Start free", href: "/auth" },
      secondary: { label: "See onboarding", href: "/onboarding" },
      note: "All plans include a free trial. No credit card required.",
    },
    visual: {
      kind: "illustration",
      image_src: "/images/illu-pricing.svg",
      image_alt: "Pricing tiers: Free, Starter, Pro, Scale",
    },
    blocks: [
      {
        type: "stats",
        eyebrow: "Simple rules",
        title: "Capacity expands with the plan.",
        body: "Seats, sites, model access, and add-ons all stay explicit.",
        items: [
          { value: "4", label: "tiers" },
          { value: "$25", label: "extra site on Scale" },
          { value: "20", label: "seats on Scale" },
        ],
      },
      {
        type: "pricing-grid",
        eyebrow: "Plans",
        title: "Pick your agency tier.",
        body: "Choose based on current site count, seat needs, and AI model access. Add more sites only when you need them.",
        items: pricingPlans,
      },
      {
        type: "faq",
        eyebrow: "Pricing questions",
        title: "A few details people usually want before they buy.",
        body: "The pricing is explicit: one site on Free and Starter, frontier models on Pro, team capacity on Scale.",
        items: faqItems,
      },
      {
        type: "cta",
        eyebrow: "Next step",
        title: "Create the workspace and start publishing today.",
        body: "The product is designed to get useful quickly, not after a long setup spiral.",
        primary: { label: "Start free", href: "/auth" },
        secondary: { label: "Set up onboarding", href: "/onboarding" },
      },
    ],
  },
  product_tour: {
    template: "workflow",
    hero: {
      eyebrow: "Product tour",
      title: "See the system from research to publish.",
      body: "The tour follows the actual workflow instead of a generic marketing loop.",
      primary: { label: "Start free", href: "/auth" },
      secondary: { label: "View pricing", href: "/pricing" },
      note: "The product is organized around a single loop: research, brief, draft, optimize, review, publish, monitor.",
    },
    visual: {
      kind: "workflow",
      steps: workflowSteps,
    },
    blocks: [
      {
        type: "timeline",
        eyebrow: "Tour",
        title: "The loop is built to stay connected.",
        body: "Each stage hands data to the next stage so you never have to re-enter context.",
        items: workflowSteps,
      },
      {
        type: "feature-grid",
        eyebrow: "Why it works",
        title: "Every stage removes one piece of manual work.",
        body: "The tool chain is small on purpose so teams can learn it quickly.",
        items: [
          {
            eyebrow: "Briefs",
            title: "One place for the plan",
            body: "Keywords, source notes, and angle decisions live in the same object.",
          },
          {
            eyebrow: "Review",
            title: "Human approval stays in the loop",
            body: "The system pauses where a person should make the call.",
          },
          {
            eyebrow: "Publish",
            title: "Distribution stays automatic",
            body: "Once approved, the article can move into the CMS without copy-paste.",
          },
        ],
      },
      {
        type: "cta",
        eyebrow: "Ready to test",
        title: "Run the flow on your own workspace.",
        body: "Start with one site, one topic, and one publish cycle.",
        primary: { label: "Create account", href: "/auth" },
        secondary: { label: "See pricing", href: "/pricing" },
      },
    ],
  },
  ai_writer: {
    template: "stack",
    hero: {
      eyebrow: "AI writer",
      title: "Drafts, angles, and outlines in one pass.",
      body: "Start from a keyword or topic and let the system shape a usable first draft.",
      primary: { label: "Try the writer", href: "/auth" },
      secondary: { label: "See the tour", href: "/product-tour" },
      note: "Useful when you want speed without losing the structure of the article.",
    },
    visual: {
      kind: "stack",
      cards: [
        {
          title: "Angles",
          body: "Compare the strongest directions before you draft.",
        },
        {
          title: "Outline",
          body: "Turn the chosen angle into headings and source notes.",
        },
        {
          title: "Voice",
          body: "Apply brand language without rewriting the whole piece.",
        },
      ],
    },
    blocks: [
      {
        type: "feature-grid",
        eyebrow: "What it does",
        title: "Write with structure, not just prompts.",
        body: "The writer is designed for actual production work, not one-off chat output.",
        items: [
          {
            eyebrow: "Topic input",
            title: "Start anywhere",
            body: "Use a keyword, topic, or a short research brief.",
          },
          {
            eyebrow: "Formatting",
            title: "Keep the article shape",
            body: "Headings, intro, and summary stay coherent from the start.",
          },
          {
            eyebrow: "Quality",
            title: "Stay close to the brief",
            body: "The draft is generated against the context you already approved.",
          },
        ],
      },
      {
        type: "timeline",
        eyebrow: "Flow",
        title: "From outline to usable draft.",
        body: "The writer keeps the article on rails so the edit pass is smaller.",
        items: workflowSteps.slice(1, 5),
      },
      {
        type: "faq",
        eyebrow: "FAQ",
        title: "A draft assistant, not a replacement for your process.",
        body: "The point is to reduce blank-page time and keep the review step visible.",
        items: faqItems.slice(0, 3),
      },
      {
        type: "cta",
        eyebrow: "Start drafting",
        title: "Generate the first pass with your voice settings.",
        body: "You keep the judgment. The system handles the scaffolding.",
        primary: { label: "Open the workspace", href: "/auth" },
        secondary: { label: "See onboarding", href: "/onboarding" },
      },
    ],
  },
  auto_blogging: {
    template: "workflow",
    hero: {
      eyebrow: "Auto blogging",
      title: "Keep publishing without manual handoffs.",
      body: "Schedule the workflow once and let the system move articles through the queue.",
      primary: { label: "Start the setup", href: "/auth" },
      secondary: { label: "See the writer", href: "/ai-writer" },
      note: "A recurring workflow is only useful if it stays predictable and reviewable.",
    },
    visual: {
      kind: "workflow",
      steps: [
        {
          step: "Queue",
          title: "Pick the topics",
          body: "Set the cadence and the target site.",
        },
        {
          step: "Brief",
          title: "Collect the inputs",
          body: "Pull the research into a usable outline.",
        },
        {
          step: "Draft",
          title: "Generate the article",
          body: "Produce a review-ready first pass.",
        },
        {
          step: "Publish",
          title: "Ship on schedule",
          body: "Send it to the CMS when it clears review.",
        },
      ],
    },
    blocks: [
      {
        type: "timeline",
        eyebrow: "Automation",
        title: "Schedule once, then keep the loop moving.",
        body: "The queue is explicit so you can see what is next and what is waiting.",
        items: [
          {
            step: "01",
            title: "Pick the cadence",
            body: "Choose how often the system should queue fresh articles.",
          },
          {
            step: "02",
            title: "Apply the guardrails",
            body: "Set the voice, audience, and approval rules.",
          },
          {
            step: "03",
            title: "Let the queue run",
            body: "Articles move from brief to draft to publish on schedule.",
          },
        ],
      },
      {
        type: "feature-grid",
        eyebrow: "Controls",
        title: "Automation without losing the workflow.",
        body: "The system still lets you interrupt, edit, or pause the loop whenever needed.",
        items: [
          {
            eyebrow: "Scheduling",
            title: "Control the cadence",
            body: "Set the rhythm once and keep the queue moving.",
          },
          {
            eyebrow: "Approval",
            title: "Pause at review",
            body: "Nothing publishes without the decision point you want.",
          },
          {
            eyebrow: "Logging",
            title: "See what shipped",
            body: "Every run leaves a clear trail in the workspace.",
          },
        ],
      },
      {
        type: "faq",
        eyebrow: "FAQ",
        title: "Built for recurring use, not one-off experiments.",
        body: "Automation only helps when you can trust the schedule and the guardrails.",
        items: faqItems.slice(0, 3),
      },
      {
        type: "cta",
        eyebrow: "Set it up",
        title: "Put a repeating content loop in place.",
        body: "The output stays predictable because the workflow stays visible.",
        primary: { label: "Create the workspace", href: "/auth" },
        secondary: { label: "See pricing", href: "/pricing" },
      },
    ],
  },
  youtube_to_blog_post: {
    template: "workflow",
    hero: {
      eyebrow: "YouTube to blog",
      title: "Turn videos into SEO-ready articles.",
      body: "Import a transcript, shape the outline, and publish a companion article without retyping the whole thing.",
      primary: { label: "Import a video", href: "/auth" },
      secondary: { label: "Read the blog", href: "/blog" },
      note: "Useful when the source material already exists in video form.",
    },
    visual: {
      kind: "workflow",
      steps: [
        {
          step: "01",
          title: "Import",
          body: "Pull the transcript and timestamps into the workspace.",
        },
        {
          step: "02",
          title: "Outline",
          body: "Transform the content into a blog-friendly structure.",
        },
        {
          step: "03",
          title: "Draft",
          body: "Generate a readable article with the right context.",
        },
        {
          step: "04",
          title: "Publish",
          body: "Send the finished post to the CMS or schedule it.",
        },
      ],
    },
    blocks: [
      {
        type: "feature-grid",
        eyebrow: "Why it works",
        title: "Make the most of the content you already produced.",
        body: "The workflow reuses the transcript and protects the original idea.",
        items: [
          {
            eyebrow: "Import",
            title: "Capture the source",
            body: "Bring the transcript and structure into the article plan.",
          },
          {
            eyebrow: "Structure",
            title: "Preserve the angle",
            body: "The outline keeps the article anchored to the video.",
          },
          {
            eyebrow: "Publish",
            title: "Ship faster",
            body: "Get a blog post out without reworking the whole transcript by hand.",
          },
        ],
      },
      {
        type: "timeline",
        eyebrow: "Workflow",
        title: "Video in. Article out.",
        body: "Every step is visible so the conversion stays easy to review.",
        items: [
          {
            step: "01",
            title: "Pull the transcript",
            body: "Upload the source video or connect the import step.",
          },
          {
            step: "02",
            title: "Shape the article",
            body: "Choose the sections, headings, and supporting details.",
          },
          {
            step: "03",
            title: "Review and publish",
            body: "Approve the final version and send it to the CMS.",
          },
        ],
      },
      {
        type: "cta",
        eyebrow: "Start the conversion",
        title: "Reuse the video you already made.",
        body: "Let the system do the blog shaping work.",
        primary: { label: "Import your first video", href: "/auth" },
        secondary: { label: "See the tour", href: "/product-tour" },
      },
    ],
  },
  ai_search_visibility: {
    template: "dashboard",
    hero: {
      eyebrow: "AI search visibility",
      title: "See when AI engines cite your work.",
      body: "Track the pages, questions, and citations that show up in answer engines and assistant outputs.",
      primary: { label: "Start tracking", href: "/auth" },
      secondary: { label: "Read the blog", href: "/blog" },
      note: "Visibility is only useful when it is attached to the content workflow.",
    },
    visual: {
      kind: "dashboard",
      cards: [
        { value: "24", label: "citations tracked" },
        { value: "9", label: "high-value questions" },
        { value: "81%", label: "coverage of target topics" },
      ],
      stack: [
        { title: "Citations", body: "Answer engines referencing 5 posts" },
        { title: "Queries", body: "3 new question clusters this week" },
        { title: "Pages", body: "4 pages ready for optimization" },
      ],
    },
    blocks: [
      {
        type: "stats",
        eyebrow: "Monitoring",
        title: "Track the questions that matter.",
        body: "The goal is to see where your content is already being used by the models.",
        items: [
          { value: "24", label: "citations tracked" },
          { value: "9", label: "priority questions" },
          { value: "4", label: "pages improving" },
        ],
      },
      {
        type: "feature-grid",
        eyebrow: "Visibility loop",
        title: "Link the citation data back to the content plan.",
        body: "Use the signals to decide which pages need a refresh.",
        items: [
          {
            eyebrow: "Citations",
            title: "See where you are referenced",
            body: "Track the sources and pages that AI engines already surface.",
          },
          {
            eyebrow: "Questions",
            title: "Spot the missing answers",
            body: "Find the queries your content should address next.",
          },
          {
            eyebrow: "Pages",
            title: "Refresh the right articles",
            body: "Tie the visibility signal to a concrete content action.",
          },
        ],
      },
      {
        type: "faq",
        eyebrow: "FAQ",
        title: "Built to support the content loop, not sit beside it.",
        body: "AI visibility only matters if you can move the signal back into the workflow.",
        items: faqItems.slice(1, 4),
      },
      {
        type: "cta",
        eyebrow: "Start monitoring",
        title: "Tie visibility data back to the content workflow.",
        body: "See what the engines are using and what still needs work.",
        primary: { label: "Create account", href: "/auth" },
        secondary: { label: "See product tour", href: "/product-tour" },
      },
    ],
  },
  google_search_console: {
    template: "dashboard",
    hero: {
      eyebrow: "Google Search Console",
      title: "Turn search data into content action.",
      body: "Connect the account, inspect the queries, and decide what to update next.",
      primary: { label: "Connect now", href: "/auth" },
      secondary: { label: "See onboarding", href: "/onboarding" },
      note: "Search data becomes much more useful when it is mapped to the article workflow.",
    },
    visual: {
      kind: "dashboard",
      cards: [
        { value: "1.2k", label: "impressions tracked" },
        { value: "84", label: "queries to review" },
        { value: "17", label: "pages with new opportunities" },
      ],
      stack: [
        { title: "Queries", body: "High-impression terms in the last 7 days" },
        { title: "Pages", body: "URLs that need a refresh" },
        { title: "Actions", body: "Briefs queued for the next cycle" },
      ],
    },
    blocks: [
      {
        type: "stats",
        eyebrow: "Search loop",
        title: "Move from impression data to content decisions.",
        body: "The goal is not just reporting. It is using the numbers to decide what to build next.",
        items: [
          { value: "84", label: "queries worth checking" },
          { value: "17", label: "pages with room to grow" },
          { value: "4", label: "actions queued" },
        ],
      },
      {
        type: "feature-grid",
        eyebrow: "What the integration does",
        title: "Keep the search data and the content plan in the same place.",
        body: "You can move from metrics to a concrete brief without leaving the product.",
        items: [
          {
            eyebrow: "Queries",
            title: "Spot the winners",
            body: "Identify the terms already earning impressions.",
          },
          {
            eyebrow: "Pages",
            title: "Find the weak spots",
            body: "See which URLs need another pass.",
          },
          {
            eyebrow: "Actions",
            title: "Queue the next brief",
            body: "Use the signal to create the next content task.",
          },
        ],
      },
      {
        type: "cta",
        eyebrow: "Connect it",
        title: "Use search data to guide the next article.",
        body: "The loop works best when the search data and the writer are connected.",
        primary: { label: "Start setup", href: "/auth" },
        secondary: { label: "Read the tour", href: "/product-tour" },
      },
    ],
  },
  wordpress: {
    template: "stack",
    hero: {
      eyebrow: "WordPress",
      title: "Publish directly to WordPress with guardrails.",
      body: "Connect once, then route draft, approval, and publish events through the same system.",
      primary: { label: "Connect WordPress", href: "/auth" },
      secondary: { label: "See onboarding", href: "/onboarding" },
      note: "Use the CMS you already trust and keep the workflow around it.",
    },
    visual: {
      kind: "stack",
      cards: [
        { title: "Connection", body: "OAuth or application password setup" },
        { title: "Drafts", body: "Push articles into the review queue" },
        { title: "Publish", body: "Send the final version when approved" },
      ],
    },
    blocks: [
      {
        type: "feature-grid",
        eyebrow: "Integration",
        title: "Keep the CMS, add the content system.",
        body: "The connector handles the handoff so the publishing step stays reliable.",
        items: [
          {
            eyebrow: "Connection",
            title: "Set it up once",
            body: "Store the credentials and target site in the workspace.",
          },
          {
            eyebrow: "Publishing",
            title: "Review before it ships",
            body: "Keep the approval step visible before the article goes live.",
          },
          {
            eyebrow: "Management",
            title: "Track every publish",
            body: "See what was sent and when it left the queue.",
          },
        ],
      },
      {
        type: "timeline",
        eyebrow: "Setup",
        title: "One connector, then the system takes over.",
        body: "The publish path should be a repeatable piece of the workflow, not a one-off task.",
        items: [
          {
            step: "01",
            title: "Connect the site",
            body: "Add the WordPress endpoint and credentials.",
          },
          {
            step: "02",
            title: "Set publish rules",
            body: "Choose categories, authors, and default formats.",
          },
          {
            step: "03",
            title: "Queue the first draft",
            body: "Run a publish cycle and confirm the output.",
          },
        ],
      },
      {
        type: "faq",
        eyebrow: "FAQ",
        title: "Keep the CMS without giving up the workflow.",
        body: "The platform is built to work around WordPress, not replace it.",
        items: faqItems.slice(0, 3),
      },
      {
        type: "cta",
        eyebrow: "Connect now",
        title: "Keep WordPress and automate the publish step.",
        body: "You keep the CMS and the system handles the handoff.",
        primary: { label: "Start connection", href: "/auth" },
        secondary: { label: "Read onboarding", href: "/onboarding" },
      },
    ],
  },
  shopify_ai_app: {
    template: "stack",
    hero: {
      eyebrow: "Shopify AI app",
      title: "Write for products, collections, and intent.",
      body: "Turn product knowledge into article and landing-page copy without losing the ecommerce context.",
      primary: { label: "Set up Shopify", href: "/auth" },
      secondary: { label: "See pricing", href: "/pricing" },
      note: "Designed for stores that want content tied to product signals.",
    },
    visual: {
      kind: "stack",
      cards: [
        { title: "Product context", body: "Use product data in the brief." },
        {
          title: "Collection pages",
          body: "Write for the category and the buyer intent.",
        },
        {
          title: "Publishing",
          body: "Route the content into the store workflow.",
        },
      ],
    },
    blocks: [
      {
        type: "feature-grid",
        eyebrow: "Ecommerce",
        title: "A content system tuned for store growth.",
        body: "Use product context to shape the article instead of generic blog output.",
        items: [
          {
            eyebrow: "Products",
            title: "Use catalog context",
            body: "Bring the product details into the brief.",
          },
          {
            eyebrow: "Collections",
            title: "Write for buying intent",
            body: "Shape the article around the collection and the shopper.",
          },
          {
            eyebrow: "Publishing",
            title: "Keep the handoff clear",
            body: "Route the final copy through the same approval step.",
          },
        ],
      },
      {
        type: "comparison",
        eyebrow: "Compared to a generic assistant",
        title: "The store context stays attached to the content.",
        body: "The article should understand the product, not just the topic.",
        rows: comparisonRows,
      },
      {
        type: "cta",
        eyebrow: "Launch it",
        title: "Connect Shopify and start with the product catalog.",
        body: "The content loop should know what is on the shelf.",
        primary: { label: "Connect now", href: "/auth" },
        secondary: { label: "See onboarding", href: "/onboarding" },
      },
    ],
  },
  micro_tools: {
    template: "grid",
    hero: {
      eyebrow: "Micro tools",
      title: "Small SEO tools that unblock the workflow.",
      body: "Use focused utilities when the main workflow needs a quick decision or a final check.",
      primary: { label: "Open a tool", href: "/auth" },
      secondary: { label: "Read the blog", href: "/blog" },
      note: "Each tool is narrow by design so the output stays obvious.",
    },
    visual: {
      kind: "grid",
      cards: toolCards,
    },
    blocks: [
      {
        type: "tool-grid",
        eyebrow: "Utilities",
        title: "Fast checks for the work in progress.",
        body: "Use these when you need a quick decision instead of a full workflow run.",
        items: toolCards,
      },
      {
        type: "faq",
        eyebrow: "FAQ",
        title: "Why keep micro tools in the product?",
        body: "A small utility often makes the difference between a draft and a finished article.",
        items: faqItems.slice(0, 3),
      },
      {
        type: "cta",
        eyebrow: "Use the tools",
        title: "Keep the quick checks where the workflow already lives.",
        body: "No separate spreadsheet or browser tab required.",
        primary: { label: "Try a tool", href: "/auth" },
        secondary: { label: "See the blog", href: "/blog" },
      },
    ],
  },
  micro_tool_detail: {
    template: "grid",
    hero: {
      eyebrow: "Micro tool detail",
      title: null,
      body: "A focused utility with one job and a tight output.",
      primary: { label: "Run the tool", href: "/auth" },
      secondary: { label: "Back to tools", href: "/micro-tools" },
      note: "Use this when one task needs a quick answer, not a full workflow.",
    },
    visual: {
      kind: "grid",
      cards: toolCards.slice(0, 3),
    },
    blocks: [
      {
        type: "tool-grid",
        eyebrow: "What it checks",
        title: "A narrow tool with a clear output.",
        body: "The result should be obvious enough to act on immediately.",
        items: toolCards.slice(0, 4),
      },
      {
        type: "timeline",
        eyebrow: "How to use it",
        title: "Open, inspect, act.",
        body: "The micro tool should take only a few seconds to run.",
        items: [
          {
            step: "01",
            title: "Provide the input",
            body: "Paste the title, query, or content snippet.",
          },
          {
            step: "02",
            title: "Inspect the result",
            body: "Use the output to make the next decision.",
          },
          {
            step: "03",
            title: "Return to the workflow",
            body: "Send the conclusion back into the larger content loop.",
          },
        ],
      },
      {
        type: "cta",
        eyebrow: "Open the workspace",
        title: "Use the micro tool where the article already lives.",
        body: "Quick utility, same system, no extra context switching.",
        primary: { label: "Run now", href: "/auth" },
        secondary: { label: "Back to micro tools", href: "/micro-tools" },
      },
    ],
  },
  blog_index: {
    template: "grid",
    hero: {
      eyebrow: "Blog",
      title: "Guides, updates, and playbooks.",
      body: "Short field notes on SEO, content operations, and the tools that keep the loop moving.",
      primary: { label: "Start reading", href: "/blog" },
      secondary: { label: "See the product", href: "/product-tour" },
      note: "The blog exists to support the workflow, not sit outside it.",
    },
    visual: {
      kind: "grid",
      cards: blogArticles,
    },
    blocks: [
      {
        type: "article-grid",
        eyebrow: "Latest",
        title: "A small set of notes with a clear angle.",
        body: "The article list stays focused on implementation rather than filler.",
        items: blogArticles,
      },
      {
        type: "quote-grid",
        eyebrow: "Why read it",
        title: "Practical guidance for the content system.",
        body: "Each post is meant to help you ship a better workflow.",
        items: testimonials,
      },
      {
        type: "cta",
        eyebrow: "Stay close to the system",
        title: "Read the playbooks and then build the workflow.",
        body: "The blog is the companion to the product tour.",
        primary: { label: "Open the tour", href: "/product-tour" },
        secondary: { label: "Create account", href: "/auth" },
      },
    ],
  },
  blog_post: {
    template: "paper",
    hero: {
      eyebrow: "Blog post",
      title: null,
      body: "Long-form notes on turning content operations into a system.",
      primary: { label: "Open the blog", href: "/blog" },
      secondary: { label: "See the tour", href: "/product-tour" },
      note: "Use the article to support the product, not distract from it.",
    },
    visual: {
      kind: "paper",
      sections: [
        {
          title: "Context",
          body: "The article introduces the problem the product solves.",
        },
        {
          title: "Insight",
          body: "The workflow becomes easier once the handoffs are explicit.",
        },
        {
          title: "Action",
          body: "Tie the content loop back to the product surface and keep moving.",
        },
      ],
    },
    blocks: [
      {
        type: "article",
        eyebrow: "Article",
        title: "A focused long-form post with a clear argument.",
        body: "The body is structured like the marketing system itself: concise, explicit, and useful.",
        sections: [
          {
            title: "Why the workflow matters",
            body: "A good article is only useful if it fits into a larger operating system.",
          },
          {
            title: "What to automate",
            body: "The repetitive research, outlining, and publish handoffs are the easiest places to start.",
          },
          {
            title: "What to keep human",
            body: "The review step still belongs to a person, especially where brand and judgment matter.",
          },
        ],
      },
      {
        type: "article-grid",
        eyebrow: "Related",
        title: "More notes from the same system.",
        body: "Use the related posts to keep the reader inside the workflow.",
        items: blogArticles.slice(0, 3),
      },
      {
        type: "cta",
        eyebrow: "Continue",
        title: "Read the other playbooks and then try the product.",
        body: "Each article should move the workflow forward.",
        primary: { label: "Open product tour", href: "/product-tour" },
        secondary: { label: "Create account", href: "/auth" },
      },
    ],
  },
  comparison_chatgpt: {
    template: "table",
    hero: {
      eyebrow: "Comparison",
      title: "ChatGPT can draft. AutoPublish AI runs the system.",
      body: "The difference is not the words alone. It is the workflow around the words.",
      primary: { label: "See the workflow", href: "/product-tour" },
      secondary: { label: "View pricing", href: "/pricing" },
      note: "Use this page to show the product-shaped gap between a chat tool and an operating system.",
    },
    visual: {
      kind: "table",
      rows: comparisonRows,
    },
    blocks: [
      {
        type: "comparison",
        eyebrow: "Why it wins",
        title: "The system owns the whole loop.",
        body: "Research, drafting, publishing, and monitoring stay connected.",
        rows: comparisonRows,
      },
      {
        type: "feature-grid",
        eyebrow: "Benefits",
        title: "What you gain when the tool becomes the workflow.",
        body: "Less context switching, fewer handoffs, and a clearer path to publish.",
        items: [
          {
            eyebrow: "Control",
            title: "Keep approvals explicit",
            body: "The human step stays visible in the loop.",
          },
          {
            eyebrow: "Speed",
            title: "Reduce the blank page time",
            body: "The brief and draft arrive together.",
          },
          {
            eyebrow: "Visibility",
            title: "Know what shipped",
            body: "Every article is tied back to the workflow that made it.",
          },
        ],
      },
      {
        type: "faq",
        eyebrow: "FAQ",
        title: "How this differs from a chat-first workflow.",
        body: "The comparison page is meant to make the workflow difference obvious.",
        items: faqItems.slice(0, 3),
      },
      {
        type: "cta",
        eyebrow: "Make the switch",
        title: "Move from prompts to a publishing system.",
        body: "Build the workflow once and keep reusing it.",
        primary: { label: "Start free", href: "/auth" },
        secondary: { label: "See the tour", href: "/product-tour" },
      },
    ],
  },
  privacy_policy: {
    template: "paper",
    hero: {
      eyebrow: "Privacy policy",
      title: "How AutoPublish AI handles data and retention.",
      body: "The product only works if the workspace rules are clear.",
      primary: { label: "Back to landing", href: "/" },
      secondary: { label: "Read terms", href: "/term-of-use" },
      note: "Legal pages should be straightforward to read and easy to find.",
    },
    visual: {
      kind: "paper",
      sections: legalSections,
    },
    blocks: [
      {
        type: "legal",
        eyebrow: "Policy",
        title: "The core rules in plain language.",
        body: "You should be able to understand the policy without reading it twice.",
        sections: legalSections,
      },
      {
        type: "cta",
        eyebrow: "Questions",
        title: "Need the terms instead?",
        body: "The legal pages stay adjacent so users can move between them easily.",
        primary: { label: "View terms", href: "/term-of-use" },
        secondary: { label: "Return home", href: "/" },
      },
    ],
  },
  term_of_use: {
    template: "paper",
    hero: {
      eyebrow: "Terms of use",
      title: "The rules for using the platform.",
      body: "The terms are written to support a clear product workflow and clear account ownership.",
      primary: { label: "Back to landing", href: "/" },
      secondary: { label: "Read privacy", href: "/privacy-policy" },
      note: "Legal content should be terse enough to scan and specific enough to act on.",
    },
    visual: {
      kind: "paper",
      sections: legalSections,
    },
    blocks: [
      {
        type: "legal",
        eyebrow: "Terms",
        title: "A short summary of platform expectations.",
        body: "The terms keep ownership, billing, and usage boundaries visible.",
        sections: legalSections,
      },
      {
        type: "cta",
        eyebrow: "Need the policy",
        title: "Move back to the privacy page if you need it.",
        body: "The legal pages are kept adjacent for easy navigation.",
        primary: { label: "Open privacy policy", href: "/privacy-policy" },
        secondary: { label: "Return home", href: "/" },
      },
    ],
  },
  auth: {
    template: "paper",
    hero: {
      eyebrow: "Sign in",
      title: "Sign in to your workspace.",
      body: "Keep your sites, briefs, and publish queue inside one account.",
      primary: { label: "Continue", href: "/onboarding" },
      secondary: { label: "See pricing", href: "/pricing" },
      note: "One account, one workflow, one place to review the output.",
    },
    visual: {
      kind: "paper",
      sections: authBullets,
    },
    blocks: [
      {
        type: "sign-in",
        eyebrow: "Workspace access",
        title: "Use the same account for product, billing, and publishing.",
        body: "The sign-in page is the gate to the rest of the workflow.",
        bullets: authBullets,
      },
      {
        type: "feature-grid",
        eyebrow: "Why it matters",
        title: "One login keeps the workflow connected.",
        body: "You should not need separate accounts for content planning and publishing.",
        items: [
          {
            eyebrow: "Account",
            title: "Workspace-first access",
            body: "All routes stay tied to the workspace identity.",
          },
          {
            eyebrow: "Billing",
            title: "Transparent spend",
            body: "Credits and usage stay easy to understand.",
          },
          {
            eyebrow: "Publishing",
            title: "Keep the queue in one place",
            body: "Drafts, approvals, and schedules all live together.",
          },
        ],
      },
    ],
  },
  onboarding: {
    template: "workflow",
    hero: {
      eyebrow: "Onboarding",
      title: "Set up the machine once.",
      body: "Create the workspace, connect the site, and make the first workflow run.",
      primary: { label: "Start onboarding", href: "/auth" },
      secondary: { label: "Read pricing", href: "/pricing" },
      note: "A clean setup is the difference between a useful system and another tool.",
    },
    visual: {
      kind: "workflow",
      steps: onboardingSteps,
    },
    blocks: [
      {
        type: "timeline",
        eyebrow: "Setup",
        title: "The first four steps are enough to get moving.",
        body: "Onboarding should remove friction, not create another project.",
        items: onboardingSteps,
      },
      {
        type: "feature-grid",
        eyebrow: "What you configure",
        title: "Brand, site, and review rules.",
        body: "Once those are in place, the workflow can run repeatably.",
        items: [
          {
            eyebrow: "Brand voice",
            title: "Keep tone consistent",
            body: "The writer should know how the team sounds.",
          },
          {
            eyebrow: "Site target",
            title: "Connect the right CMS",
            body: "Use the site settings to define the destination.",
          },
          {
            eyebrow: "Review step",
            title: "Choose the approval point",
            body: "Decide where human judgment needs to stop the flow.",
          },
        ],
      },
      {
        type: "cta",
        eyebrow: "Finish setup",
        title: "Complete the onboarding and run the first workflow.",
        body: "The product is most useful once the first loop has shipped.",
        primary: { label: "Open the workspace", href: "/auth" },
        secondary: { label: "See the tour", href: "/product-tour" },
      },
    ],
  },
};
