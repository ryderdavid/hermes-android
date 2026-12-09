import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// One topic a chat can be about: the Material icon name Hermes answers with,
/// the rounded icon drawn for it, and the title words that suggest it on the
/// device.
@immutable
class ChatTopic {
  const ChatTopic(this.name, this.icon, this.keywords);

  /// The Material Symbols name, as Hermes is asked to reply with it.
  final String name;
  final IconData icon;

  /// Lower-case words or phrases. A phrase (with a space) matches only as a
  /// whole; a single word also matches its plural and, from five letters,
  /// longer words it starts (`print` → `printing`).
  final List<String> keywords;
}

/// The topics a chat icon can show, about 190 of them (design D1). Order is
/// the tie-break: problems and actions first, then subjects, then the
/// generic ones, so "Update Claude Code" reads as an update before code.
// dart format off
const List<ChatTopic> chatTopics = [
  // Problems and actions.
  ChatTopic('bug_report', HermesIcons.bugReport, [
    'bug', 'error', 'crash', 'crashes', 'crashing', 'broken', 'failing',
    'failed', 'failure', 'exception', 'debug', 'debugging', 'regression',
    'not loading', 'not working', 'doesn\'t work', 'stuck', 'hang',
  ]),
  ChatTopic('warning', HermesIcons.warning, [
    'warning', 'outage', 'incident', 'down', 'danger', 'risk', 'emergency',
  ]),
  ChatTopic('system_update', HermesIcons.systemUpdate, [
    'update', 'upgrade', 'upgrading', 'install', 'installing', 'installation',
    'version', 'patch', 'changelog',
  ]),
  ChatTopic('rocket_launch', HermesIcons.rocketLaunch, [
    'deploy', 'deployment', 'launch', 'release', 'ship', 'shipping it',
    'publish', 'rollout',
  ]),
  ChatTopic('cloud_sync', HermesIcons.cloudSync, [
    'backup', 'restic', 'rsync', 'snapshot', 'restore', 'time machine',
  ]),
  ChatTopic('sync', HermesIcons.sync, [
    'sync', 'syncing', 'synchronise', 'synchronize', 'mirror',
  ]),
  ChatTopic('compare_arrows', HermesIcons.compareArrows, [
    'vs', 'versus', 'compare', 'comparison', 'comparing', 'difference',
    'alternative', 'alternatives', 'better than',
  ]),
  ChatTopic('swap_horiz', HermesIcons.swapHoriz, [
    'migrate', 'migration', 'convert', 'conversion', 'switch to', 'move to',
    'port to',
  ]),
  ChatTopic('summarize', HermesIcons.summarize, [
    'summary', 'summarize', 'summarise', 'tldr', 'recap', 'digest',
  ]),
  ChatTopic('translate', HermesIcons.translate, [
    'translate', 'translation', 'spanish', 'french', 'german', 'japanese',
    'chinese', 'localisation', 'localization', 'l10n',
  ]),
  ChatTopic('speed', HermesIcons.speed, [
    'performance', 'slow', 'speed', 'latency', 'optimise', 'optimize',
    'optimization', 'optimisation', 'benchmark', 'faster',
  ]),
  ChatTopic('delete', HermesIcons.delete, [
    'delete', 'remove', 'cleanup', 'clean up', 'uninstall', 'purge', 'prune',
  ]),
  ChatTopic('fact_check', HermesIcons.factCheck, [
    'audit', 'checks', 'qa', 'test', 'tests', 'testing', 'fact check',
    'validate', 'validation', 'verify',
  ]),
  ChatTopic('rate_review', HermesIcons.rateReview, [
    'review', 'feedback', 'critique', 'code review',
  ]),
  ChatTopic('edit_note', HermesIcons.editNote, [
    'write', 'writing', 'draft', 'essay', 'blog', 'article', 'rewrite',
    'copywriting', 'story', 'poem',
  ]),
  ChatTopic('spellcheck', HermesIcons.spellcheck, [
    'grammar', 'proofread', 'spelling', 'typo', 'typos',
  ]),

  // Servers, code and devices.
  ChatTopic('dns', HermesIcons.dns, [
    'server', 'dns', 'host', 'hosting', 'vps', 'nas', 'proxmox', 'homelab',
    'home lab', 'uptime', 'daemon', 'systemd', 'docker', 'container',
    'kubernetes', 'k8s', 'miniserver', 'unraid', 'truenas',
  ]),
  ChatTopic('terminal', HermesIcons.terminal, [
    'terminal', 'shell', 'bash', 'zsh', 'cli', 'command', 'commands', 'ssh',
    'tmux', 'script', 'codex',
  ]),
  ChatTopic('code', HermesIcons.code, [
    'code', 'coding', 'programming', 'refactor', 'function', 'repo',
    'repository', 'github', 'git', 'commit', 'branch', 'merge', 'flutter',
    'dart', 'python', 'rust', 'javascript', 'typescript', 'kotlin', 'swift',
    'compile', 'gradle', 'xcode', 'sdk',
  ]),
  ChatTopic('data_object', HermesIcons.dataObject, [
    'json', 'yaml', 'toml', 'schema', 'regex', 'xml',
  ]),
  ChatTopic('api', HermesIcons.api, [
    'api', 'endpoint', 'endpoints', 'webhook', 'rest', 'graphql', 'openapi',
  ]),
  ChatTopic('hub', HermesIcons.hub, [
    'integration', 'integrations', 'connector', 'connectors', 'mcp', 'hub',
  ]),
  ChatTopic('account_tree', HermesIcons.accountTree, [
    'architecture', 'structure', 'hierarchy', 'diagram', 'org chart',
    'workflow',
  ]),
  ChatTopic('table_chart', HermesIcons.tableChart, [
    'database', 'sql', 'postgres', 'postgresql', 'sqlite', 'mysql', 'table',
    'spreadsheet', 'csv', 'excel', 'sheets',
  ]),
  ChatTopic('storage', HermesIcons.storage, [
    'disk', 'drive', 'ssd', 'hdd', 'raid', 'zfs', 'volume', 'storage',
    'partition',
  ]),
  ChatTopic('cloud', HermesIcons.cloud, [
    'cloud', 'aws', 'gcp', 'azure', 's3', 'cloudflare', 'bucket',
  ]),
  ChatTopic('vpn_lock', HermesIcons.vpnLock, [
    'vpn', 'tailscale', 'wireguard', 'zerotier', 'headscale',
  ]),
  ChatTopic('router', HermesIcons.router, [
    'network', 'networking', 'router', 'lan', 'ip', 'port', 'ports', 'dhcp',
    'firewall', 'subnet', 'mesh', 'unifi',
  ]),
  ChatTopic('wifi', HermesIcons.wifi, ['wifi', 'wi-fi', 'wireless']),
  ChatTopic('bluetooth', HermesIcons.bluetooth, [
    'bluetooth', 'pairing', 'earbuds', 'airpods',
  ]),
  ChatTopic('usb', HermesIcons.usb, ['usb', 'cable', 'adapter', 'dongle']),
  ChatTopic('signal_cellular_alt', HermesIcons.signalCellularAlt, [
    'cellular', 'carrier', 'sim', 'esim', '5g', 'lte', 'signal strength',
    'data plan', 'roaming',
  ]),
  ChatTopic('key', HermesIcons.key, [
    'key', 'api key', 'token', 'credential', 'credentials', 'secret',
    'secrets', 'passkey', 'ssh key',
  ]),
  ChatTopic('security', HermesIcons.security, [
    'security', 'secure', 'auth', 'authentication', 'password', '2fa', 'mfa',
    'permission', 'permissions', 'encrypt', 'encryption', 'malware', 'virus',
    'phishing', 'scam',
  ]),
  ChatTopic('lock', HermesIcons.lock, ['lock', 'locked', 'privacy']),
  ChatTopic('smart_toy', HermesIcons.smartToy, [
    'agent', 'bot', 'assistant', 'ai', 'llm', 'gpt', 'chatgpt', 'claude',
    'hermes', 'gemini', 'ollama', 'openai', 'anthropic', 'chatbot',
  ]),
  ChatTopic('psychology', HermesIcons.psychology, [
    'prompt', 'prompts', 'reasoning', 'thinking', 'psychology', 'mindset',
  ]),
  ChatTopic('auto_awesome', HermesIcons.autoAwesome, [
    'generate', 'generated', 'generation', 'magic', 'ai art', 'midjourney',
    'stable diffusion',
  ]),
  ChatTopic('memory', HermesIcons.memory, [
    'ram', 'cpu', 'gpu', 'hardware', 'chip', 'processor', 'overclock',
  ]),
  ChatTopic('developer_board', HermesIcons.developerBoard, [
    'raspberry', 'arduino', 'esp32', 'esphome', 'firmware', 'microcontroller',
    'pcb', 'circuit', 'soldering',
  ]),
  ChatTopic('auto_mode', HermesIcons.autoMode, [
    'automation', 'automate', 'automations', 'routine', 'routines',
    'shortcut', 'shortcuts', 'zapier', 'n8n',
  ]),
  ChatTopic('handyman', HermesIcons.handyman, [
    'tools', 'tool', 'toolset', 'toolsets', 'skill', 'skills', 'plugin',
    'plugins',
  ]),
  ChatTopic('extension', HermesIcons.extension, [
    'extension', 'extensions', 'addon', 'add-on', 'mod', 'mods',
  ]),
  ChatTopic('monitor_heart', HermesIcons.monitorHeart, [
    'monitoring', 'monitor', 'health check', 'alerting', 'observability',
    'grafana', 'prometheus',
  ]),
  ChatTopic('history', HermesIcons.history, [
    'history', 'log', 'logs', 'audit log', 'changes',
  ]),
  ChatTopic('dashboard', HermesIcons.dashboard, [
    'dashboard', 'dashboards', 'overview', 'homepage', 'widget', 'widgets',
  ]),
  ChatTopic('web', HermesIcons.web, [
    'webui', 'frontend', 'front end', 'ui', 'ux', 'interface',
    'page', 'screen',
  ]),
  ChatTopic('language', HermesIcons.language, [
    'website', 'web', 'browser', 'html', 'css', 'domain', 'http', 'https',
    'chrome', 'firefox', 'safari', 'url', 'seo',
  ]),
  ChatTopic('link', HermesIcons.link, ['link', 'links', 'redirect']),
  ChatTopic('rss_feed', HermesIcons.rssFeed, [
    'rss', 'feed', 'feeds', 'subscribe', 'subscription feed',
  ]),
  ChatTopic('phone_android', HermesIcons.phoneAndroid, [
    'android', 'phone', 'apk', 'mobile', 'app', 'pixel', 'fold', 'samsung',
    'galaxy', 'oneplus',
  ]),
  ChatTopic('phone_iphone', HermesIcons.phoneIphone, [
    'iphone', 'ios', 'ipad', 'apple watch', 'testflight',
  ]),
  ChatTopic('tablet_android', HermesIcons.tabletAndroid, [
    'tablet', 'kindle fire', 'fire hd',
  ]),
  ChatTopic('laptop_mac', HermesIcons.laptopMac, [
    'mac', 'macbook', 'laptop', 'macos', 'imac', 'finder',
  ]),
  ChatTopic('computer', HermesIcons.computer, [
    'pc', 'desktop', 'windows', 'linux', 'ubuntu', 'debian', 'arch',
    'computer', 'monitor setup',
  ]),
  ChatTopic('keyboard', HermesIcons.keyboard, [
    'keyboard', 'keyboards', 'typing', 'keybinding', 'keybindings', 'hotkey',
  ]),
  ChatTopic('watch', HermesIcons.watch, [
    'watch', 'smartwatch', 'wear os', 'wearos', 'garmin', 'fitbit',
  ]),
  ChatTopic('tv', HermesIcons.tv, [
    'tv', 'television', 'chromecast', 'roku', 'apple tv', 'shield',
  ]),
  ChatTopic('speaker', HermesIcons.speaker, [
    'speaker', 'speakers', 'sonos', 'soundbar', 'hifi', 'amplifier',
  ]),
  ChatTopic('devices', HermesIcons.devices, ['devices', 'device', 'gadget']),
  ChatTopic('qr_code', HermesIcons.qrCode, ['qr', 'barcode', 'scan']),

  // Making things.
  ChatTopic('print', HermesIcons.print, [
    'print', 'printer', 'printing', 'bambu', 'prusa', 'slicer', 'slice',
    'slicing', 'filament', '3d print', 'nozzle',
  ]),
  ChatTopic('view_in_ar', HermesIcons.viewInAr, [
    '3d', 'cad', 'stl', 'mesh', 'blender', 'fusion', 'onshape', 'openscad',
    'grip', 'enclosure', 'bracket',
  ]),
  ChatTopic('straighten', HermesIcons.straighten, [
    'measure', 'measurement', 'measurements', 'dimensions', 'tolerance',
    'calibrate', 'calibration',
  ]),
  ChatTopic('construction', HermesIcons.construction, [
    'construction', 'renovation', 'repair', 'repairs', 'diy', 'remodel',
    'drill', 'woodworking',
  ]),
  ChatTopic('chair', HermesIcons.chair, [
    'furniture', 'desk', 'chair', 'sofa', 'couch', 'ikea', 'shelf',
  ]),
  ChatTopic('palette', HermesIcons.palette, [
    'design', 'color', 'colors', 'colour', 'colours', 'theme', 'themes',
    'palette', 'style', 'styling', 'figma', 'mockup', 'logo', 'branding',
    'material you',
  ]),
  ChatTopic('brush', HermesIcons.brush, [
    'drawing', 'draw', 'art', 'paint', 'painting', 'sketch', 'illustration',
  ]),
  ChatTopic('photo_camera', HermesIcons.photoCamera, [
    'photo', 'camera', 'picture', 'image', 'photography', 'immich', 'lens',
    'wallpaper', 'screenshot',
  ]),
  ChatTopic('videocam', HermesIcons.videocam, [
    'video', 'youtube', 'stream', 'streaming', 'recording', 'webcam', 'obs',
  ]),
  ChatTopic('slideshow', HermesIcons.slideshow, [
    'slides', 'presentation', 'deck', 'keynote', 'powerpoint',
  ]),
  ChatTopic('description', HermesIcons.description, [
    'document', 'doc', 'docs', 'pdf', 'readme', 'report', 'docx', 'resume',
    'cv', 'letter',
  ]),
  ChatTopic('sticky_note_2', HermesIcons.stickyNote2, [
    'note', 'notes', 'obsidian', 'journal', 'notion', 'memo',
  ]),

  // Learning and ideas.
  ChatTopic('school', HermesIcons.school, [
    'learn', 'learning', 'course', 'study', 'studying', 'school', 'class',
    'lesson', 'tutorial', 'homework', 'university', 'college',
  ]),
  ChatTopic('menu_book', HermesIcons.menuBook, [
    'book', 'reading', 'kindle', 'novel', 'wiki', 'chapter', 'audiobook',
  ]),
  ChatTopic('quiz', HermesIcons.quiz, ['quiz', 'trivia', 'exam', 'puzzle']),
  ChatTopic('science', HermesIcons.science, [
    'science', 'experiment', 'lab', 'chemistry', 'physics', 'astronomy',
  ]),
  ChatTopic('biotech', HermesIcons.biotech, [
    'biology', 'dna', 'genetics', 'genome', 'microscope',
  ]),
  ChatTopic('calculate', HermesIcons.calculate, [
    'math', 'maths', 'calculate', 'calculation', 'formula', 'equation',
    'calculator', 'statistics',
  ]),
  ChatTopic('lightbulb', HermesIcons.lightbulb, [
    'idea', 'ideas', 'brainstorm', 'brainstorming', 'concept', 'suggestion',
    'suggestions', 'tips', 'inspiration',
  ]),
  ChatTopic('travel_explore', HermesIcons.travelExplore, [
    'research', 'explore', 'discover', 'investigate', 'deep dive',
  ]),
  ChatTopic('flag', HermesIcons.flag, [
    'goal', 'goals', 'okr', 'okrs', 'milestone', 'milestones', 'objective',
    'resolution',
  ]),
  ChatTopic('timeline', HermesIcons.timeline, [
    'roadmap', 'timeline', 'phases', 'gantt',
  ]),
  ChatTopic('checklist', HermesIcons.checklist, [
    'todo', 'to-do', 'checklist', 'tasks', 'task', 'backlog', 'beads',
    'chores list',
  ]),
  ChatTopic('task_alt', HermesIcons.taskAlt, [
    'done', 'complete', 'completed', 'finish', 'finished',
  ]),
  ChatTopic('inventory_2', HermesIcons.inventory2, [
    'inventory', 'archive', 'archives', 'organize', 'organise', 'sort',
    'sorting', 'filing', 'declutter',
  ]),
  ChatTopic('folder', HermesIcons.folder, [
    'folder', 'folders', 'file', 'files', 'directory', 'project files',
  ]),
  ChatTopic('bookmark', HermesIcons.bookmark, [
    'bookmark', 'bookmarks', 'read later', 'reading list',
  ]),
  ChatTopic('bar_chart', HermesIcons.barChart, [
    'chart', 'charts', 'graph', 'data', 'stats', 'analytics', 'metrics',
    'kpi', 'visualization', 'visualisation',
  ]),
  ChatTopic('trending_up', HermesIcons.trendingUp, [
    'stocks', 'stock', 'market', 'markets', 'growth', 'portfolio', 'etf',
    'investing', 'invest', 'investment',
  ]),

  // Money and work.
  ChatTopic('currency_bitcoin', HermesIcons.currencyBitcoin, [
    'bitcoin', 'crypto', 'ethereum', 'blockchain', 'wallet address',
  ]),
  ChatTopic('request_quote', HermesIcons.requestQuote, [
    'budget', 'budgets', 'quote', 'estimate', 'expense', 'expenses',
    'spending', 'quarterly',
  ]),
  ChatTopic('receipt_long', HermesIcons.receiptLong, [
    'receipt', 'receipts', 'tax return', 'reimbursement',
  ]),
  ChatTopic('account_balance', HermesIcons.accountBalance, [
    'bank', 'banking', 'finance', 'finances', 'tax', 'taxes', 'loan',
    'mortgage', 'irs', 'hmrc', 'accounting',
  ]),
  ChatTopic('savings', HermesIcons.savings, [
    'savings', 'save money', 'retirement', 'pension', '401k', 'ira',
  ]),
  ChatTopic('credit_card', HermesIcons.creditCard, [
    'credit card', 'debit', 'card', 'cards', 'apple pay', 'google pay',
  ]),
  ChatTopic('payments', HermesIcons.payments, [
    'money', 'payment', 'pay', 'bill', 'bills', 'invoice', 'invoices',
    'price', 'cost', 'costs', 'refund', 'salary',
  ]),
  ChatTopic('workspace_premium', HermesIcons.workspacePremium, [
    'subscription', 'subscriptions', 'premium', 'pricing', 'plan tier',
    'membership',
  ]),
  ChatTopic('sell', HermesIcons.sell, [
    'sell', 'selling', 'ebay', 'marketplace', 'listing', 'resale',
  ]),
  ChatTopic('storefront', HermesIcons.storefront, [
    'store', 'shop', 'business', 'ecommerce', 'shopify', 'etsy', 'startup',
  ]),
  ChatTopic('campaign', HermesIcons.campaign, [
    'marketing', 'campaign', 'ads', 'advertising', 'promotion',
    'social media', 'announcement',
  ]),
  ChatTopic('gavel', HermesIcons.gavel, [
    'legal', 'law', 'lawyer', 'contract', 'contracts', 'court', 'nda',
    'terms', 'lawsuit', 'license', 'licence',
  ]),
  ChatTopic('policy', HermesIcons.policy, [
    'policy', 'policies', 'compliance', 'gdpr', 'regulation',
  ]),
  ChatTopic('handshake', HermesIcons.handshake, [
    'deal', 'negotiation', 'negotiate', 'partnership', 'agreement',
  ]),
  ChatTopic('work', HermesIcons.work, [
    'work', 'job', 'jobs', 'career', 'interview', 'hiring', 'office',
    'manager', 'promotion review', 'linkedin',
  ]),
  ChatTopic('support_agent', HermesIcons.supportAgent, [
    'support', 'helpdesk', 'customer service', 'customer',
  ]),
  ChatTopic('groups', HermesIcons.groups, [
    'team', 'teams', 'people', 'meetup', 'community', 'club',
  ]),
  ChatTopic('person', HermesIcons.person, [
    'profile', 'person', 'contact', 'contacts', 'user', 'account', 'bio',
  ]),

  // Communication.
  ChatTopic('mail', HermesIcons.mail, [
    'email', 'mail', 'inbox', 'gmail', 'fastmail', 'newsletter', 'outlook',
  ]),
  ChatTopic('chat', HermesIcons.chat, [
    'message', 'messages', 'slack', 'discord', 'telegram', 'signal',
    'whatsapp', 'sms', 'imessage', 'text message',
  ]),
  ChatTopic('forum', HermesIcons.forum, [
    'discussion', 'thread', 'forum', 'reddit', 'debate',
  ]),
  ChatTopic('call', HermesIcons.call, ['call', 'calls', 'phone call']),
  ChatTopic('notifications', HermesIcons.notifications, [
    'notification', 'notifications', 'alert', 'alerts', 'push', 'ntfy',
  ]),
  ChatTopic('share', HermesIcons.share, ['share', 'sharing']),
  ChatTopic('mic', HermesIcons.mic, [
    'voice', 'dictation', 'microphone', 'speech', 'tts', 'transcribe',
    'transcription', 'whisper',
  ]),
  ChatTopic('record_voice_over', HermesIcons.recordVoiceOver, [
    'talk', 'pitch', 'speaker notes', 'public speaking', 'narration',
  ]),
  ChatTopic('newspaper', HermesIcons.newspaper, [
    'news', 'headlines', 'press',
  ]),
  ChatTopic('public', HermesIcons.public, [
    'world', 'global', 'politics', 'election', 'country', 'geography',
  ]),

  // Home and life.
  ChatTopic('sensors', HermesIcons.sensors, [
    'home assistant', 'sensor', 'sensors', 'zigbee', 'zwave', 'z-wave',
    'matter', 'smart home', 'homekit', 'motion',
  ]),
  ChatTopic('light', HermesIcons.light, [
    'lights', 'lighting', 'lamp', 'bulb', 'hue', 'led',
  ]),
  ChatTopic('thermostat', HermesIcons.thermostat, [
    'thermostat', 'heating', 'temperature', 'hvac', 'cooling', 'heat pump',
    'nest',
  ]),
  ChatTopic('bolt', HermesIcons.bolt, [
    'power', 'energy', 'electricity', 'solar', 'ups', 'outlet', 'wattage',
  ]),
  ChatTopic('battery_charging_full', HermesIcons.batteryChargingFull, [
    'battery', 'charge', 'charging', 'charger',
  ]),
  ChatTopic('water_drop', HermesIcons.waterDrop, [
    'water', 'leak', 'leaking', 'plumbing', 'hose', 'sprinkler', 'rain',
    'humidity', 'pipe', 'pipes',
  ]),
  ChatTopic('yard', HermesIcons.yard, [
    'garden', 'gardening', 'yard', 'lawn', 'plant', 'irrigation', 'seeds',
    'vegetables', 'compost',
  ]),
  ChatTopic('local_florist', HermesIcons.localFlorist, [
    'flowers', 'flower', 'bouquet', 'florist',
  ]),
  ChatTopic('eco', HermesIcons.eco, [
    'environment', 'climate', 'sustainability', 'recycling', 'recycle',
    'carbon',
  ]),
  ChatTopic('park', HermesIcons.park, [
    'tree', 'trees', 'park', 'hiking', 'hike', 'nature', 'outdoors',
    'camping', 'trail',
  ]),
  ChatTopic('wb_sunny', HermesIcons.wbSunny, [
    'weather', 'forecast', 'sun', 'sunny', 'heatwave', 'uv',
  ]),
  ChatTopic('ac_unit', HermesIcons.acUnit, [
    'snow', 'winter', 'cold', 'freezer', 'frost', 'ski', 'skiing',
  ]),
  ChatTopic('home', HermesIcons.home, [
    'house', 'home', 'apartment', 'rent', 'moving', 'landlord', 'lease',
    'household', 'condo',
  ]),
  ChatTopic('real_estate_agent', HermesIcons.realEstateAgent, [
    'real estate', 'property', 'realtor', 'house hunting', 'listing price',
  ]),
  ChatTopic('cleaning_services', HermesIcons.cleaningServices, [
    'clean', 'cleaning', 'chores', 'laundry', 'vacuum', 'dishes',
  ]),
  ChatTopic('pets', HermesIcons.pets, [
    'pet', 'dog', 'cat', 'vet', 'puppy', 'kitten', 'litter', 'dog food',
  ]),
  ChatTopic('family_restroom', HermesIcons.familyRestroom, [
    'family', 'kids', 'children', 'parents', 'parenting', 'mom', 'dad',
  ]),
  ChatTopic('child_care', HermesIcons.childCare, [
    'baby', 'toddler', 'childcare', 'daycare', 'nanny',
  ]),
  ChatTopic('favorite', HermesIcons.favorite, [
    'love', 'relationship', 'dating', 'wedding', 'anniversary', 'partner',
  ]),
  ChatTopic('card_giftcard', HermesIcons.cardGiftcard, [
    'gift', 'gifts', 'present', 'presents', 'christmas', 'wishlist',
  ]),
  ChatTopic('cake', HermesIcons.cake, ['birthday', 'cake', 'birthdays']),
  ChatTopic('celebration', HermesIcons.celebration, [
    'party', 'celebration', 'celebrate', 'new year', 'halloween',
  ]),
  ChatTopic('confirmation_number', HermesIcons.confirmationNumber, [
    'ticket', 'tickets', 'concert', 'concerts', 'festival', 'theatre',
    'theater',
  ]),
  ChatTopic('mood', HermesIcons.mood, [
    'mood', 'feelings', 'emotion', 'emotions', 'happy', 'sad', 'anxious',
    'anxiety',
  ]),
  ChatTopic('self_improvement', HermesIcons.selfImprovement, [
    'meditation', 'mindfulness', 'wellbeing', 'well-being', 'stress',
    'habit', 'habits', 'therapy',
  ]),
  ChatTopic('bedtime', HermesIcons.bedtime, [
    'sleep', 'sleeping', 'bedtime', 'insomnia', 'nap',
  ]),
  ChatTopic('medical_services', HermesIcons.medicalServices, [
    'health', 'doctor', 'medical', 'symptoms', 'symptom', 'pain',
    'hospital', 'injury', 'diagnosis', 'blood',
  ]),
  ChatTopic('medication', HermesIcons.medication, [
    'medication', 'medicine', 'pill', 'pills', 'dose', 'prescription',
    'supplement', 'supplements', 'vitamin',
  ]),
  ChatTopic('fitness_center', HermesIcons.fitnessCenter, [
    'fitness', 'workout', 'gym', 'exercise', 'training', 'strength',
    'weights', 'lifting',
  ]),
  ChatTopic('directions_run', HermesIcons.directionsRun, [
    'running', 'marathon', 'jog', 'jogging', '5k', '10k',
  ]),
  ChatTopic('directions_bike', HermesIcons.directionsBike, [
    'bike', 'cycling', 'bicycle', 'ride', 'peloton',
  ]),
  ChatTopic('pool', HermesIcons.pool, ['swim', 'swimming', 'pool', 'beach']),
  ChatTopic('sports_soccer', HermesIcons.sportsSoccer, [
    'soccer', 'football', 'nfl', 'sport', 'sports', 'match', 'league',
    'packers', 'score', 'playoffs',
  ]),
  ChatTopic('sports_esports', HermesIcons.sportsEsports, [
    'game', 'games', 'gaming', 'steam', 'xbox', 'playstation', 'nintendo',
    'switch game', 'minecraft',
  ]),
  ChatTopic('music_note', HermesIcons.musicNote, [
    'music', 'song', 'spotify', 'playlist', 'album', 'guitar', 'piano',
    'band', 'lyrics',
  ]),
  ChatTopic('headphones', HermesIcons.headphones, [
    'podcast', 'podcasts', 'headphones', 'listen', 'listening',
  ]),
  ChatTopic('movie', HermesIcons.movie, [
    'media', 'movie', 'film', 'show', 'shows', 'netflix', 'plex', 'jellyfin',
    'series', 'episode', 'anime',
  ]),
  ChatTopic('restaurant_menu', HermesIcons.restaurantMenu, [
    'recipe', 'cooking', 'cook', 'bake', 'baking', 'kitchen', 'ingredients',
  ]),
  ChatTopic('restaurant', HermesIcons.restaurant, [
    'food', 'restaurant', 'dinner', 'lunch', 'breakfast', 'eat', 'eating',
    'meal', 'diet', 'nutrition', 'calories',
  ]),
  ChatTopic('local_cafe', HermesIcons.localCafe, [
    'coffee', 'cafe', 'espresso', 'tea', 'latte',
  ]),
  ChatTopic('local_bar', HermesIcons.localBar, [
    'wine', 'beer', 'cocktail', 'cocktails', 'drinks', 'bar', 'whisky',
  ]),
  ChatTopic('checkroom', HermesIcons.checkroom, [
    'clothes', 'clothing', 'outfit', 'fashion', 'wardrobe', 'shoes', 'jacket',
  ]),
  ChatTopic('content_cut', HermesIcons.contentCut, [
    'haircut', 'hair', 'barber', 'salon',
  ]),
  ChatTopic('shopping_cart', HermesIcons.shoppingCart, [
    'shopping', 'buy', 'buying', 'purchase', 'order', 'orders', 'amazon',
    'groceries', 'grocery', 'cart',
  ]),
  ChatTopic('local_shipping', HermesIcons.localShipping, [
    'shipping', 'delivery', 'package', 'tracking', 'parcel', 'ups', 'fedex',
    'usps', 'courier',
  ]),

  // Time.
  ChatTopic('schedule', HermesIcons.schedule, [
    'schedule', 'cron', 'timer', 'reminder', 'reminders', 'recurring',
    'daily', 'nightly', 'weekly', 'hourly', 'deadline',
  ]),
  ChatTopic('alarm', HermesIcons.alarm, ['alarm', 'alarms', 'wake up']),
  ChatTopic('calendar_month', HermesIcons.calendarMonth, [
    'calendar', 'event', 'events', 'meeting', 'meetings', 'appointment',
    'agenda', 'plans', 'weekend',
  ]),

  // Getting around.
  ChatTopic('flight', HermesIcons.flight, [
    'flight', 'fly', 'airport', 'airline', 'trip', 'travel', 'vacation',
    'holiday', 'itinerary', 'lisbon', 'paris', 'tokyo', 'london',
  ]),
  ChatTopic('hotel', HermesIcons.hotel, [
    'hotel', 'airbnb', 'stay', 'booking', 'lodging', 'hostel',
  ]),
  ChatTopic('luggage', HermesIcons.luggage, [
    'packing', 'luggage', 'suitcase', 'carry-on',
  ]),
  ChatTopic('map', HermesIcons.map, [
    'map', 'maps', 'route', 'directions', 'navigation', 'location',
    'address', 'gps',
  ]),
  ChatTopic('directions_car', HermesIcons.directionsCar, [
    'car', 'cars', 'drive', 'driving', 'vehicle', 'tesla', 'ev', 'mechanic',
    'tire', 'tyres', 'tires',
  ]),
  ChatTopic('local_gas_station', HermesIcons.localGasStation, [
    'gas', 'fuel', 'petrol', 'diesel',
  ]),
  ChatTopic('train', HermesIcons.train, [
    'train', 'transit', 'subway', 'commute', 'metro', 'bus',
  ]),
  ChatTopic('sailing', HermesIcons.sailing, [
    'boat', 'sailing', 'sea', 'ocean', 'kayak',
  ]),

  // Generic, last.
  ChatTopic('accessibility_new', HermesIcons.accessibilityNew, [
    'accessibility', 'a11y', 'talkback', 'screen reader', 'contrast',
  ]),
  ChatTopic('verified', HermesIcons.verified, [
    'verified', 'verification', 'certificate', 'certificates', 'ssl', 'tls',
  ]),
  ChatTopic('block', HermesIcons.block, ['block', 'blocked', 'ban', 'spam']),
  ChatTopic('emoji_events', HermesIcons.emojiEvents, [
    'award', 'awards', 'win', 'winner', 'contest', 'competition', 'trophy',
  ]),
  ChatTopic('volunteer_activism', HermesIcons.volunteerActivism, [
    'charity', 'donate', 'donation', 'volunteer', 'volunteering',
  ]),
  ChatTopic('star', HermesIcons.star, ['rating', 'ratings', 'favourite']),
  ChatTopic('tag', HermesIcons.tag, ['hashtag', 'tags', 'label', 'labels']),
  ChatTopic('settings', HermesIcons.settings, [
    'settings', 'config', 'configuration', 'setup', 'set up', 'configure',
    'preferences', 'options', 'enable', 'disable',
  ]),
  ChatTopic('tune', HermesIcons.tune, ['tune', 'tuning', 'adjust']),
  ChatTopic('format_list_bulleted', HermesIcons.formatListBulleted, [
    'list', 'lists', 'ranking', 'top 10', 'enumerate',
  ]),
  ChatTopic('search', HermesIcons.search, [
    'search', 'find', 'lookup', 'look up', 'locate', 'where is',
  ]),
  ChatTopic('info', HermesIcons.info, [
    'identify', 'info', 'information', 'about', 'what is', 'who is',
    'current',
  ]),
  ChatTopic('help', HermesIcons.help, [
    'help', 'question', 'how do', 'how to', 'why', 'explain', 'confused',
  ]),
];
// dart format on

final Map<String, ChatTopic> _topicsByName = {
  for (final topic in chatTopics) topic.name: topic,
};

/// The topic named [name], or null when it is not in the vocabulary — the
/// check every answer from Hermes goes through.
ChatTopic? chatTopicNamed(String? name) =>
    name == null ? null : _topicsByName[name.trim().toLowerCase()];

/// Picks the topic that best fits [title] on the device: a whole-phrase
/// match scores 3, a whole word 2, and a longer word it starts 1. Ties go to
/// the earlier topic. Returns null when nothing matches.
ChatTopic? matchChatTopic(String title) {
  final words = title
      .toLowerCase()
      .replaceAll('’', '\'')
      .split(RegExp(r"[^a-z0-9'+-]+"))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return null;
  final padded = ' ${words.join(' ')} ';
  ChatTopic? best;
  var bestScore = 0;
  for (final topic in chatTopics) {
    var score = 0;
    for (final keyword in topic.keywords) {
      if (keyword.contains(' ') && padded.contains(' $keyword ')) score += 3;
    }
    // Each distinct word of the title counts once per topic, at its best
    // fit: "automations" does not score for both "automation" and
    // "automations", nor "Claude … Claude" twice.
    for (final word in words.toSet()) {
      var best = 0;
      for (final keyword in topic.keywords) {
        if (keyword.contains(' ')) continue;
        if (word == keyword ||
            word == '${keyword}s' ||
            word == '${keyword}es') {
          best = 2;
          break;
        }
        if (keyword.length >= 5 && word.startsWith(keyword)) best = 1;
      }
      score += best;
    }
    if (score > bestScore) {
      best = topic;
      bestScore = score;
    }
  }
  return best;
}
