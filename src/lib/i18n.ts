export type Locale = "en" | "vi";

export interface Messages {
  nav: {
    feed: string;
    books: string;
    topics: string;
    library: string;
    radar: string;
    interview: string;
    search: string;
    write: string;
    newPost: string;
    newPostDesc: string;
    newBook: string;
    newBookDesc: string;
    uploadMedia: string;
    uploadMediaDesc: string;
  };
  feed: {
    marginNote: string;
    casualIntro: string;
    allTopics: string;
    openTopicHub: string;
    published: string;
    drafts: string;
    ordered: string;
    newest: string;
    allLangs: string;
    filterPlaceholder: string;
    noMatchesTitle: string;
    noMatchesSubtitle: string;
    writeNewPost: string;
    minRead: string;
    edit: string;
    authorDeskTitle: string;
    authorDeskDesc: string;
    newBookBtn: string;
    mediaPdfsBtn: string;
    bookshelfTitle: string;
    allBooksLink: string;
    topicsTitle: string;
    manageLink: string;
    showing: string;
    of: string;
    prevPage: string;
    nextPage: string;
  };
  article: {
    backToFeed: string;
    onThisPage: string;
    share: string;
    linkCopied: string;
    edit: string;
    readInVietnamese: string;
    readInEnglish: string;
    translateToVi: string;
    translateToEn: string;
    seriesLabel: string;
    partOf: string;
    previous: string;
    next: string;
    moreIn: string;
  };
  books: {
    eyebrow: string;
    title: string;
    subtitle: string;
    newBook: string;
    allBooks: string;
    searchPlaceholder: string;
    overview: string;
    read: string;
    pdfEyebrow: string;
    pdfTitle: string;
    pdfSubtitle: string;
    uploadPdf: string;
    readPdfMode: string;
  };
  categories: {
    eyebrow: string;
    title: string;
    subtitle: string;
    addCategory: string;
    articlesCount: string;
    booksCount: string;
    explore: string;
  };
  library: {
    eyebrow: string;
    title: string;
    subtitle: string;
    continueReading: string;
    openReader: string;
    readBtn: string;
    continueBtn: string;
    embedBtn: string;
    copiedBtn: string;
  };
  editor: {
    back: string;
    write: string;
    split: string;
    preview: string;
    published: string;
    draft: string;
    publish: string;
    update: string;
    saving: string;
    titlePlaceholderPost: string;
    titlePlaceholderChapter: string;
    livePreview: string;
  };
  pdfReader: {
    library: string;
    contents: string;
    bookmarks: string;
    webcomic: string;
    single: string;
    spread: string;
    gapless: string;
    spaced: string;
    notes: string;
    notesTitle: string;
    sendNotes: string;
    exitZen: string;
    loading: string;
    pageLabel: string;
  };
  footer: {
    tagline: string;
  };
  radar: {
    eyebrow: string;
    title: string;
    subtitle: string;
    fetchNow: string;
    fetching: string;
    schedulerTitle: string;
    enabledLabel: string;
    intervalLabel: string;
    publishModeLabel: string;
    publishDirect: string;
    saveAsDraft: string;
    maxPerRunLabel: string;
    lastRun: string;
    nextRun: string;
    neverRun: string;
    topicsTitle: string;
    sourcesTitle: string;
    addSourceTitle: string;
    sourceNamePlaceholder: string;
    sourceUrlPlaceholder: string;
    addSourceBtn: string;
    historyTitle: string;
    noRunsYet: string;
    mobileCronTitle: string;
    addedLabel: string;
    skippedLabel: string;
  };
  pwa: {
    installTitle: string;
    installDesc: string;
    installBtn: string;
    dismissBtn: string;
    iosHint: string;
    offlineBadge: string;
    offlineTitle: string;
    offlineDesc: string;
    backHome: string;
    retry: string;
  };
  appearance: {
    title: string;
    themes: string;
    lightThemes: string;
    darkThemes: string;
    weatherThemes: string;
    weatherEffects: string;
    fontSize: string;
    lightness: string;
    warmFilter: string;
    typography: string;
    lineSpacing: string;
    compact: string;
    normal: string;
    airy: string;
    reset: string;
    syncedTo: string;
  };
  account: {
    signIn: string;
    createAccount: string;
    signOut: string;
    username: string;
    displayName: string;
    password: string;
    signInSubmit: string;
    registerSubmit: string;
    switchToRegister: string;
    switchToLogin: string;
    accountDesc: string;
    guestPrompt: string;
    readProgressTitle: string;
    articlesRead: string;
    inProgress: string;
    unread: string;
    read: string;
    allStatus: string;
    markRead: string;
    markUnread: string;
    completedBadge: string;
    signInToTrack: string;
    dashboard: string;
  };
}

export const MESSAGES: Record<Locale, Messages> = {
  en: {
    nav: {
      feed: "Feed",
      books: "Books",
      topics: "Topics",
      library: "Library",
      radar: "Radar",
      interview: "Interview",
      search: "Search…",
      write: "Write",
      newPost: "New Technical Post",
      newPostDesc: "Essay, diagram or study note",
      newBook: "New Book",
      newBookDesc: "Multi-chapter handbook",
      uploadMedia: "Upload Media / PDF",
      uploadMediaDesc: "Videos, images, PDF books",
    },
    feed: {
      marginNote: "~ grab a coffee & poke around",
      casualIntro:
        "My personal engineering notebook — bite-sized system design notes, algorithms, backend deep dives, and reading logs.",
      allTopics: "All Posts",
      openTopicHub: "Open Topic Hub",
      published: "Published",
      drafts: "Drafts",
      ordered: "Ordered (Part 1 → 4)",
      newest: "Newest",
      allLangs: "All",
      filterPlaceholder: "Filter notes…",
      noMatchesTitle: "Nothing matches this filter yet",
      noMatchesSubtitle: "Jot down a new engineering note, diagram, or walkthrough in the studio.",
      writeNewPost: "Write New Note",
      minRead: "min read",
      edit: "Edit",
      authorDeskTitle: "Writer's Desk",
      authorDeskDesc:
        "Keep essays, multi-chapter books, Mermaid flows, videos, and PDF books organized in one cozy place.",
      newBookBtn: "New Book",
      mediaPdfsBtn: "Media & PDFs",
      bookshelfTitle: "Field Bookshelf",
      allBooksLink: "All books →",
      topicsTitle: "Topics",
      manageLink: "Manage →",
      showing: "Showing",
      of: "of",
      prevPage: "Previous",
      nextPage: "Next",
    },
    article: {
      backToFeed: "Feed",
      onThisPage: "On this page",
      share: "Share",
      linkCopied: "Copied!",
      edit: "Edit",
      readInVietnamese: "Đọc bản Tiếng Việt",
      readInEnglish: "Read in English",
      translateToVi: "+ Translate (VI)",
      translateToEn: "+ Translate (EN)",
      seriesLabel: "Series",
      partOf: "of",
      previous: "Previous",
      next: "Next",
      moreIn: "More in",
    },
    books: {
      eyebrow: "Bound Volumes",
      title: "Engineering Books & Handbooks",
      subtitle:
        "Multi-chapter guides organized into Parts & Chapters — built for deep system design notes, JVM internals, and reference manuals.",
      newBook: "New Book",
      allBooks: "All Books",
      searchPlaceholder: "Search books…",
      overview: "Overview",
      read: "Read",
      pdfEyebrow: "Web-Comic & Book Mode",
      pdfTitle: "PDF Reference Books",
      pdfSubtitle:
        "Read uploaded PDFs in continuous Web-Comic scroll, Single Page, or 2-Page Spread with Sepia/Night filters.",
      uploadPdf: "Upload PDF Book",
      readPdfMode: "Read in Web-Comic / Book Mode →",
    },
    categories: {
      eyebrow: "Shelf Index",
      title: "Engineering Topics & Categories",
      subtitle:
        "Browse articles and multi-chapter handbooks by domain, or add a new shelf anytime.",
      addCategory: "Add Category",
      articlesCount: "articles",
      booksCount: "books",
      explore: "Explore →",
    },
    library: {
      eyebrow: "Media & PDF Vault",
      title: "Documents, Videos & Images Library",
      subtitle:
        "Store PDF books, walkthrough clips, and diagrams. Open PDFs in Web-Comic/Book Reader or copy Markdown embeds.",
      continueReading: "Continue",
      openReader: "Open Book / Comic Reader",
      readBtn: "Read",
      continueBtn: "Continue",
      embedBtn: "Embed",
      copiedBtn: "Copied",
    },
    editor: {
      back: "Back",
      write: "Write",
      split: "Split",
      preview: "Preview",
      published: "Published",
      draft: "Draft",
      publish: "Publish",
      update: "Update",
      saving: "Saving…",
      titlePlaceholderPost: "Article Title…",
      titlePlaceholderChapter: "Chapter Title…",
      livePreview: "Live Notebook Preview",
    },
    pdfReader: {
      library: "Library",
      contents: "Contents",
      bookmarks: "Bookmarks",
      webcomic: "Web-Comic",
      single: "Single",
      spread: "2-Page",
      gapless: "Gapless",
      spaced: "Spaced",
      notes: "Notes",
      notesTitle: "Book Study Notes",
      sendNotes: "Turn Notes into Blog Post",
      exitZen: "Exit Zen (F)",
      loading: "Loading PDF book pages…",
      pageLabel: "Page",
    },
    footer: {
      tagline: "A casual digital garden for engineering notes, diagrams & books",
    },
    radar: {
      eyebrow: "Automated Topic Radar",
      title: "Topic Feed & Auto-Importer",
      subtitle:
        "Automatically polls curated engineering feeds (Cloudflare, Netflix Tech, AWS, Spring, Kubernetes, Hugging Face, web.dev, Dev.to, Hacker News) and imports relevant digests into your notebook.",
      fetchNow: "Fetch New Articles Now",
      fetching: "Fetching & indexing…",
      schedulerTitle: "Auto-Sync Scheduler",
      enabledLabel: "Automatic background polling",
      intervalLabel: "Check frequency",
      publishModeLabel: "When matching articles arrive",
      publishDirect: "Publish directly to Feed",
      saveAsDraft: "Save as Draft for review",
      maxPerRunLabel: "Max new articles per run",
      lastRun: "Last sync",
      nextRun: "Next check",
      neverRun: "Not synced yet",
      topicsTitle: "Subscribed Engineering Topics",
      sourcesTitle: "Curated Sources",
      addSourceTitle: "Add Custom RSS / Atom Feed",
      sourceNamePlaceholder: "Feed name (e.g., ByteByteGo)",
      sourceUrlPlaceholder: "https://example.com/rss.xml",
      addSourceBtn: "Add Feed",
      historyTitle: "Recent Sync Runs & Imported Articles",
      noRunsYet: "No sync runs yet — click \"Fetch New Articles Now\" to run your first import.",
      mobileCronTitle: "Mobile PWA & System Cron",
      addedLabel: "added",
      skippedLabel: "skipped",
    },
    pwa: {
      installTitle: "Install Folio App",
      installDesc: "Add to your phone Home Screen for quick reading & offline access.",
      installBtn: "Install",
      dismissBtn: "Later",
      iosHint: "On iPhone/iPad: tap Share (↑) then \"Add to Home Screen\".",
      offlineBadge: "Offline mode · viewing cached notebook pages",
      offlineTitle: "You are currently offline",
      offlineDesc:
        "No network connection detected. Cached notebook pages and your Home Feed remain available offline.",
      backHome: "Back to Cached Feed",
      retry: "Try Again",
    },
    appearance: {
      title: "Reader Appearance",
      themes: "Background Theme",
      lightThemes: "Light Papers",
      darkThemes: "Night Papers",
      weatherThemes: "Seasons & Weather",
      weatherEffects: "Ambient weather motion",
      fontSize: "Font Size",
      lightness: "Screen Lightness",
      warmFilter: "Warm Night Filter",
      typography: "Typeface",
      lineSpacing: "Line Spacing",
      compact: "Compact",
      normal: "Normal",
      airy: "Airy",
      reset: "Reset defaults",
      syncedTo: "Synced to",
    },
    account: {
      signIn: "Sign In",
      dashboard: "My dashboard",
      createAccount: "Create Account",
      signOut: "Sign Out",
      username: "Username",
      displayName: "Display Name",
      password: "Password",
      signInSubmit: "Sign In to Folio",
      registerSubmit: "Create Account",
      switchToRegister: "New here? Create an account",
      switchToLogin: "Already have an account? Sign in",
      accountDesc:
        "Your reading progress, read/unread badges, and appearance settings stay tied to your account — across any phone or computer.",
      guestPrompt: "Sign in to track read articles and sync progress across devices.",
      readProgressTitle: "Your Reading Progress",
      articlesRead: "read",
      inProgress: "in progress",
      unread: "Unread",
      read: "Read",
      allStatus: "All Status",
      markRead: "Mark as Read",
      markUnread: "Mark Unread",
      completedBadge: "Read",
      signInToTrack: "Sign in to save reading progress",
    },
  },
  vi: {
    nav: {
      feed: "Bảng tin",
      books: "Tủ sách",
      topics: "Chủ đề",
      library: "Thư viện",
      radar: "Tự động",
      interview: "Phỏng vấn",
      search: "Tìm bài…",
      write: "Viết bài",
      newPost: "Bài viết kỹ thuật mới",
      newPostDesc: "Ghi chú, sơ đồ hoặc bài chuyên sâu",
      newBook: "Tạo sách mới",
      newBookDesc: "Sổ tay nhiều chương (kiểu GitBook)",
      uploadMedia: "Tải lên Media / PDF",
      uploadMediaDesc: "Video, hình ảnh, sách PDF",
    },
    feed: {
      marginNote: "~ pha ly cà phê rồi đọc từ từ nhé",
      casualIntro:
        "Sổ tay kỹ thuật cá nhân — nơi lưu ghi chú system design, thuật toán, backend và kinh nghiệm đọc sách.",
      allTopics: "Tất cả bài",
      openTopicHub: "Mở trang chủ đề",
      published: "Đã đăng",
      drafts: "Bản nháp",
      ordered: "Theo thứ tự (Phần 1 → 4)",
      newest: "Mới nhất",
      allLangs: "Tất cả",
      filterPlaceholder: "Lọc bài viết…",
      noMatchesTitle: "Chưa có bài viết nào khớp bộ lọc",
      noMatchesSubtitle: "Viết ngay một ghi chú kỹ thuật, sơ đồ hoặc hướng dẫn mới.",
      writeNewPost: "Viết bài mới",
      minRead: "phút đọc",
      edit: "Sửa",
      authorDeskTitle: "Góc viết bài",
      authorDeskDesc:
        "Lưu trữ bài blog, sách nhiều chương, sơ đồ Mermaid, video và file PDF gọn gàng một nơi.",
      newBookBtn: "Tạo sách",
      mediaPdfsBtn: "Kho Media & PDF",
      bookshelfTitle: "Kệ sách kỹ thuật",
      allBooksLink: "Xem tất cả →",
      topicsTitle: "Chủ đề",
      manageLink: "Quản lý →",
      showing: "Hiển thị",
      of: "/",
      prevPage: "Trước",
      nextPage: "Sau",
    },
    article: {
      backToFeed: "Bảng tin",
      onThisPage: "Mục lục",
      share: "Chia sẻ",
      linkCopied: "Đã chép!",
      edit: "Chỉnh sửa",
      readInVietnamese: "Đọc bản Tiếng Việt",
      readInEnglish: "Read in English",
      translateToVi: "+ Dịch sang VI",
      translateToEn: "+ Dịch sang EN",
      seriesLabel: "Chuỗi bài",
      partOf: "/",
      previous: "Trước",
      next: "Tiếp",
      moreIn: "Bài cùng chủ đề",
    },
    books: {
      eyebrow: "Tủ sách hệ thống",
      title: "Sách & Sổ tay Kỹ thuật",
      subtitle:
        "Tài liệu chuyên sâu chia theo Phần và Chương — phù hợp ghi chú thiết kế hệ thống, JVM và kiến trúc phần mềm.",
      newBook: "Tạo sách mới",
      allBooks: "Tất cả sách",
      searchPlaceholder: "Tìm sách…",
      overview: "Tổng quan",
      read: "Đọc ngay",
      pdfEyebrow: "Đọc kiểu Truyện cuộn & Sách",
      pdfTitle: "Sách PDF Tham Khảo",
      pdfSubtitle:
        "Đọc file PDF mượt mà dạng Web-Comic cuộn dọc, Trang đơn hoặc 2 Trang đôi kèm chế độ Ban đêm/Giấy ấm.",
      uploadPdf: "Tải lên sách PDF",
      readPdfMode: "Mở trình đọc Web-Comic / Sách →",
    },
    categories: {
      eyebrow: "Phân loại kiến thức",
      title: "Chủ đề & Danh mục Kỹ thuật",
      subtitle:
        "Khám phá bài viết và sách theo từng lĩnh vực hoặc tự thêm danh mục mới bất kỳ lúc nào.",
      addCategory: "Thêm chủ đề",
      articlesCount: "bài viết",
      booksCount: "sách",
      explore: "Xem ngay →",
    },
    library: {
      eyebrow: "Kho tài liệu & Media",
      title: "Thư viện PDF, Video & Hình ảnh",
      subtitle:
        "Lưu sách PDF, video demo và sơ đồ. Mở PDF bằng trình đọc Web-Comic/Sách hoặc chép mã nhúng Markdown.",
      continueReading: "Đọc tiếp",
      openReader: "Mở trình đọc Sách / Web-Comic",
      readBtn: "Đọc",
      continueBtn: "Đọc tiếp",
      embedBtn: "Nhúng",
      copiedBtn: "Đã chép",
    },
    editor: {
      back: "Quay lại",
      write: "Soạn thảo",
      split: "Chia đôi",
      preview: "Xem trước",
      published: "Công khai",
      draft: "Bản nháp",
      publish: "Đăng bài",
      update: "Cập nhật",
      saving: "Đang lưu…",
      titlePlaceholderPost: "Tiêu đề bài viết…",
      titlePlaceholderChapter: "Tiêu đề chương…",
      livePreview: "Xem trước trực tiếp",
    },
    pdfReader: {
      library: "Thư viện",
      contents: "Mục lục",
      bookmarks: "Đánh dấu",
      webcomic: "Truyện cuộn",
      single: "Trang đơn",
      spread: "2 Trang",
      gapless: "Liền mạch",
      spaced: "Tách trang",
      notes: "Ghi chú",
      notesTitle: "Ghi chú khi đọc sách",
      sendNotes: "Chuyển thành bài viết",
      exitZen: "Thoát Zen (F)",
      loading: "Đang tải trang sách PDF…",
      pageLabel: "Trang",
    },
    footer: {
      tagline: "Sổ tay cá nhân lưu trữ ghi chú kỹ thuật, sơ đồ và sách",
    },
    radar: {
      eyebrow: "Tự động săn bài kỹ thuật",
      title: "Radar Chủ Đề & Nhập Bài Tự Động",
      subtitle:
        "Tự động quét các nguồn blog kỹ thuật uy tín (Cloudflare, Netflix Tech, AWS, Spring, Kubernetes, Hugging Face, web.dev, Dev.to, Hacker News) theo chủ đề bạn chọn và thêm vào hệ thống.",
      fetchNow: "Quét & Nhập bài mới ngay",
      fetching: "Đang quét nguồn bài…",
      schedulerTitle: "Lịch chạy tự động",
      enabledLabel: "Bật tự động quét định kỳ",
      intervalLabel: "Tần suất kiểm tra",
      publishModeLabel: "Khi tìm thấy bài phù hợp",
      publishDirect: "Đăng trực tiếp lên Bảng tin",
      saveAsDraft: "Lưu thành Bản nháp để duyệt",
      maxPerRunLabel: "Số bài tối đa mỗi lần quét",
      lastRun: "Lần quét gần nhất",
      nextRun: "Lần kiểm tra kế tiếp",
      neverRun: "Chưa chạy lần nào",
      topicsTitle: "Chủ đề đang theo dõi",
      sourcesTitle: "Danh sách nguồn RSS / API",
      addSourceTitle: "Thêm nguồn RSS / Atom tùy chỉnh",
      sourceNamePlaceholder: "Tên nguồn (VD: ByteByteGo)",
      sourceUrlPlaceholder: "https://example.com/rss.xml",
      addSourceBtn: "Thêm nguồn",
      historyTitle: "Lịch sử quét & Bài viết đã thêm",
      noRunsYet: "Chưa có lần chạy nào — bấm \"Quét & Nhập bài mới ngay\" để nhập bài đầu tiên.",
      mobileCronTitle: "Ứng dụng điện thoại (PWA) & Cron hệ thống",
      addedLabel: "đã thêm",
      skippedLabel: "bỏ qua",
    },
    pwa: {
      installTitle: "Cài đặt ứng dụng Folio",
      installDesc: "Thêm vào Màn hình chính điện thoại để đọc nhanh và xem ngoại tuyến.",
      installBtn: "Cài đặt",
      dismissBtn: "Để sau",
      iosHint: "Trên iPhone/iPad: bấm Chia sẻ (↑) rồi chọn \"Thêm vào MH chính\".",
      offlineBadge: "Đang ngoại tuyến · đang xem trang đã lưu bộ nhớ đệm",
      offlineTitle: "Bạn đang ngoại tuyến",
      offlineDesc:
        "Không có kết nối mạng. Các bài viết đã mở và Bảng tin đã lưu đệm vẫn đọc được bình thường.",
      backHome: "Về Bảng tin đã lưu",
      retry: "Thử lại",
    },
    appearance: {
      title: "Giao diện đọc bài",
      themes: "Màu nền trang",
      lightThemes: "Nền sáng dịu mắt",
      darkThemes: "Nền tối ban đêm",
      weatherThemes: "Mùa & Thời tiết",
      weatherEffects: "Hiệu ứng thời tiết (tuyết, mưa…)",
      fontSize: "Cỡ chữ",
      lightness: "Độ sáng màn hình",
      warmFilter: "Lọc ánh sáng xanh ấm",
      typography: "Phông chữ",
      lineSpacing: "Giãn dòng",
      compact: "Gọn",
      normal: "Vừa",
      airy: "Thoáng",
      reset: "Mặc định",
      syncedTo: "Đã đồng bộ:",
    },
    account: {
      dashboard: "Bảng tiến độ",
      signIn: "Đăng nhập",
      createAccount: "Tạo tài khoản",
      signOut: "Đăng xuất",
      username: "Tên đăng nhập",
      displayName: "Tên hiển thị",
      password: "Mật khẩu",
      signInSubmit: "Đăng nhập Folio",
      registerSubmit: "Tạo tài khoản mới",
      switchToRegister: "Chưa có tài khoản? Đăng ký ngay",
      switchToLogin: "Đã có tài khoản? Đăng nhập",
      accountDesc:
        "Tiến độ đọc bài, trạng thái đã đọc/chưa đọc và giao diện tùy chỉnh luôn gắn với tài khoản — đồng bộ mọi thiết bị.",
      guestPrompt: "Đăng nhập để lưu danh sách bài đã đọc và đồng bộ nhiều thiết bị.",
      readProgressTitle: "Tiến độ đọc của bạn",
      articlesRead: "đã đọc",
      inProgress: "đang đọc",
      unread: "Chưa đọc",
      read: "Đã đọc",
      allStatus: "Mọi trạng thái",
      markRead: "Đánh dấu đã đọc",
      markUnread: "Đánh dấu chưa đọc",
      completedBadge: "Đã đọc",
      signInToTrack: "Đăng nhập để lưu tiến độ đọc",
    },
  },
};
