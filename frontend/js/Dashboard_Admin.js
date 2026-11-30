(() => {
  const API_BASE_URL = window.BASE_URL || window.location.origin;
  const adminApp = document.getElementById("adminApp");
  const authState = document.getElementById("authState");
  const authRetryButton = document.getElementById("authRetryButton");
  const dashboardContent = document.getElementById("dashboardContent");
  const dashboardOfflineState = document.getElementById("dashboardOfflineState");
  const dashboardReloadButton = document.getElementById("dashboardReloadButton");
  const summaryCards = document.getElementById("summaryCards");
  const totalCulinary = document.getElementById("totalCulinary");
  const totalCategories = document.getElementById("totalCategories");
  const totalUsers = document.getElementById("totalUsers");
  const culinaryCards = document.getElementById("culinaryCards");
  const culinaryEmpty = document.getElementById("culinaryEmpty");
  const numberFormatter = new Intl.NumberFormat("id-ID");

  const DASHBOARD_CACHE_KEY = "mangan_yukk_admin_dashboard_v1";

  // State Pagination Admin (20 data per halaman)
  let allKulinerData = [];
  let currentAdminPage = 1;
  const itemsPerPageAdmin = 20;
  let cachedTempat = null;
  let cachedKuliner = null;
  let kulinerCacheTime = 0;
  let inflightBundlePromise = null;

  function showDashboardOffline() {
    if (dashboardContent) dashboardContent.hidden = true;
    if (dashboardOfflineState) dashboardOfflineState.hidden = false;
  }

  function hideDashboardOffline() {
    if (dashboardOfflineState) dashboardOfflineState.hidden = true;
    if (dashboardContent) dashboardContent.hidden = false;
  }

  function readDashboardCache() {
    try {
      const raw = localStorage.getItem(DASHBOARD_CACHE_KEY);
      if (!raw) return null;
      const parsed = JSON.parse(raw);
      if (!parsed || typeof parsed !== "object") return null;
      if (parsed._cachedAt && Date.now() - parsed._cachedAt > 60000) return null;
      return parsed;
    } catch (_) {
      return null;
    }
  }

  function writeDashboardCache(payload) {
    try {
      localStorage.setItem(
        DASHBOARD_CACHE_KEY,
        JSON.stringify({
          ...payload,
          _cachedAt: Date.now(),
        })
      );
    } catch (_) {}
  }

  function setStorageItemSafe(key, value) {
    try {
      localStorage.setItem(key, value);
    } catch (_) {}
  }

  function removeStorageItemSafe(key) {
    try {
      localStorage.removeItem(key);
    } catch (_) {}
  }

  async function getJson(url, options = {}) {
    const response = await fetch(url, { ...options, credentials: "include" });
    const rawText = await response.text();
    let result = {};

    if (rawText) {
      try {
        result = JSON.parse(rawText);
      } catch {
        const error = new Error(`Respons server tidak valid (HTTP ${response.status}).`);
        error.status = response.status;
        error.isServerError = response.status >= 500;
        throw error;
      }
    }

    if (!response.ok) {
      const fallbackMsg =
        response.status >= 500
          ? `Gangguan server sementara (HTTP ${response.status}).`
          : `Permintaan gagal (HTTP ${response.status}).`;
      const error = new Error(result.message || fallbackMsg);
      error.status = response.status;
      error.isServerError = response.status >= 500;
      throw error;
    }

    return result;
  }

  async function fetchTempatDanKulinerCached(forceRefresh = false) {
    if (
      !forceRefresh &&
      Array.isArray(cachedTempat) &&
      Array.isArray(cachedKuliner) &&
      kulinerCacheTime &&
      Date.now() - kulinerCacheTime < 60000
    ) {
      return {
        tempat: cachedTempat,
        kuliner: cachedKuliner,
      };
    }

    if (!forceRefresh && inflightBundlePromise) {
      return inflightBundlePromise;
    }

    inflightBundlePromise = (async () => {
      const [jsonTempat, jsonKuliner] = await Promise.all([
        getJson(`${API_BASE_URL}/api/tempat_kuliner.php`),
        getJson(`${API_BASE_URL}/api/kuliner.php`),
      ]);

      if (!jsonTempat.status || !Array.isArray(jsonTempat.data)) {
        throw new Error("Format data tempat kuliner tidak sesuai.");
      }
      if (!jsonKuliner.status || !Array.isArray(jsonKuliner.data)) {
        throw new Error("Format data kuliner tidak sesuai.");
      }

      cachedTempat = jsonTempat.data;
      cachedKuliner = jsonKuliner.data;
      kulinerCacheTime = Date.now();

      return {
        tempat: cachedTempat,
        kuliner: cachedKuliner,
      };
    })().finally(() => {
      inflightBundlePromise = null;
    });

    return inflightBundlePromise;
  }

  function mapTempatDanKuliner(tempat = [], kuliner = []) {
    const kulinerMap = new Map();
    kuliner.forEach((k) => {
      kulinerMap.set(String(k.id_kuliner), k);
    });

    return tempat.map((item) => {
      const detailKuliner = kulinerMap.get(String(item.id_kuliner)) || {};
      const ratingVal = Number(
        item.rata_rata_rating ??
          detailKuliner.rata_rata_rating ??
          item.rating ??
          detailKuliner.rating ??
          0
      );

      return {
        ...item,
        nama_kuliner: item.nama_kuliner || detailKuliner.nama_kuliner || detailKuliner.nama || "",
        kategori: detailKuliner.kategori || detailKuliner.nama_kategori || item.kategori || "",
        deskripsi: detailKuliner.deskripsi || detailKuliner.deskripsi_kuliner || "",
        foto: item.foto || detailKuliner.foto || "",
        harga:
          item.harga !== undefined && item.harga !== null
            ? item.harga
            : detailKuliner.harga ?? 0,
        rata_rata_rating: Number.isFinite(ratingVal) ? ratingVal : 0,
      };
    });
  }

  // --- CEK AKSES ADMIN SECARA SENYAP (SILENT CHECK) TANPA LOADING SCREEN ---
  async function checkAdminAccess() {
    if (authState) authState.hidden = true;
    if (adminApp) adminApp.hidden = false;
    if (!navigator.onLine) {
      showDashboardOffline();
      return;
    }
    hideDashboardOffline();

    const cached = readDashboardCache();
    if (cached) {
      if (cached.summary) applySummaryData(cached.summary);
      if (Array.isArray(cached.culinary) && cached.culinary.length > 0) {
        allKulinerData = cached.culinary;
        currentAdminPage = 1;
        renderCulinaryWithPagination();
      }
    }

    loadDashboardSummary(cached);

    try {
      const result = await getJson(`${API_BASE_URL}/api/me.php`);

      if (!result.status || !result.role) {
        throw new Error(result.message || "Status akun tidak dapat diverifikasi.");
      }

      if (result.role !== "admin") {
        removeStorageItemSafe("user");
        setStorageItemSafe("role", result.role);
        window.location.replace("index.html");
        return;
      }

      setStorageItemSafe("user", JSON.stringify(result.data || {}));
      setStorageItemSafe("role", result.role);
    } catch (error) {
      if (error.status === 401) {
        removeStorageItemSafe("user");
        removeStorageItemSafe("role");
        const returnTo = encodeURIComponent("Dashboard_Admin.html");
        window.location.replace(`login.html?returnTo=${returnTo}`);
        return;
      }
      if (error.isServerError || (error.status && error.status >= 500)) {
        console.warn("Endpoint me.php mengembalikan error server (5xx), mempertahankan tampilan dashboard:", error);
      } else {
        console.error("Validasi sesi senyap gagal:", error);
      }
    }
  }

  function getCount(value) {
    if (value === null || value === undefined || value === "") return 0;
    const count = Number(value);
    if (!Number.isFinite(count) || count < 0) {
      throw new Error("Data ringkasan dari server tidak valid.");
    }
    return count;
  }

  function applySummaryData(data) {
    if (totalCulinary) {
      const culinaryCount =
        data.total_tempat !== undefined && data.total_tempat !== null
          ? data.total_tempat
          : data.total_kuliner;
      totalCulinary.textContent = numberFormatter.format(getCount(culinaryCount));
    }
    if (totalCategories) {
      totalCategories.textContent = numberFormatter.format(getCount(data.total_kategori));
    }
    if (totalUsers) {
      totalUsers.textContent = numberFormatter.format(getCount(data.total_user));
    }
    if (summaryCards) {
      summaryCards.hidden = false;
    }
  }

  function resolvePhoto(value) {
    const photo = String(value || "").trim();
    if (!photo) return "https://placehold.co/400x300/e0e0e0/555555?text=Kuliner";
    if (/^https?:\/\//i.test(photo) || photo.startsWith("/")) return photo;
    if (photo.startsWith("uploads/")) return `${API_BASE_URL}/${photo}`;
    return `${API_BASE_URL}/uploads/${photo.replace(/^\/+/, "")}`;
  }

  window.changeAdminPage = function (page) {
    const totalPages = Math.max(1, Math.ceil(allKulinerData.length / itemsPerPageAdmin));
    if (page < 1 || page > totalPages) return;
    currentAdminPage = page;
    renderCulinaryWithPagination();
    window.scrollTo({ top: 0, behavior: "smooth" });
  };

  function renderCulinaryWithPagination() {
    culinaryCards.replaceChildren();
    const paginationContainer = document.getElementById("paginationContainer");

    culinaryEmpty.hidden = allKulinerData.length > 0;
    culinaryCards.hidden = allKulinerData.length === 0;

    if (allKulinerData.length === 0) {
      if (paginationContainer) paginationContainer.innerHTML = "";
      return;
    }

    const startIndex = (currentAdminPage - 1) * itemsPerPageAdmin;
    const endIndex = startIndex + itemsPerPageAdmin;
    const paginatedItems = allKulinerData.slice(startIndex, endIndex);
    const fragment = document.createDocumentFragment();

    paginatedItems.forEach((item) => {
      const title =
        String(item.nama_tempat || item.nama_kuliner || item.nama || "").trim() || "Kuliner";
      const card = document.createElement("div");
      card.className = "culinary-card culinary-card-static";

      const photo = document.createElement("img");
      photo.className = "culinary-photo";
      photo.decoding = "async";
      photo.src = resolvePhoto(item.foto || item.foto_tempat || item.foto_kuliner);
      photo.alt = title;
      photo.addEventListener(
        "error",
        () => {
          photo.src = "https://placehold.co/400x300/e0e0e0/555555?text=Kuliner";
        },
        { once: true }
      );

      const content = document.createElement("div");
      content.className = "culinary-card-content";

      const heading = document.createElement("h3");
      heading.className = "culinary-card-title";
      heading.textContent = title;

      const address = document.createElement("p");
      address.className = "culinary-card-address";
      const locationIcon = document.createElement("iconify-icon");
      locationIcon.setAttribute("icon", "material-symbols:location-on");
      locationIcon.setAttribute("aria-hidden", "true");
      const addressText = document.createElement("span");
      addressText.textContent = item.alamat || item.nama_tempat || "Alamat belum tersedia";
      address.append(locationIcon, addressText);

      const footer = document.createElement("div");
      footer.className = "culinary-card-footer";
      const price = Number(item.harga);
      const priceText = document.createElement("span");
      priceText.textContent =
        item.harga !== null &&
        item.harga !== undefined &&
        item.harga !== "" &&
        Number.isFinite(price)
          ? `Rp. ${numberFormatter.format(price)}`
          : "Harga belum tersedia";

      const rating = document.createElement("span");
      rating.className = "culinary-card-rating";
      const starIcon = document.createElement("iconify-icon");
      starIcon.setAttribute("icon", "material-symbols:star-rounded");
      starIcon.setAttribute("aria-hidden", "true");
      const ratingValue = Number(item.rata_rata_rating);
      const ratingText = document.createElement("span");
      ratingText.textContent = (Number.isFinite(ratingValue) ? ratingValue : 0).toFixed(1);
      rating.append(starIcon, ratingText);
      footer.append(priceText, rating);
      content.append(heading, address, footer);
      card.append(photo, content);
      fragment.append(card);
    });

    culinaryCards.append(fragment);
    renderAdminPaginationControls();
  }

  function renderAdminPaginationControls() {
    const paginationContainer = document.getElementById("paginationContainer");
    if (!paginationContainer) return;

    const totalPages = Math.max(1, Math.ceil(allKulinerData.length / itemsPerPageAdmin));
    if (totalPages <= 1) {
      paginationContainer.innerHTML = "";
      return;
    }

    let html = `
      <button type="button" class="pagination-arrow" aria-label="Halaman sebelumnya" onclick="changeAdminPage(${currentAdminPage - 1})" ${currentAdminPage === 1 ? "disabled" : ""}>
        <iconify-icon icon="mdi:chevron-left" aria-hidden="true" style="font-size: 14px; display: flex; align-items: center; justify-content: center;"></iconify-icon>
      </button>
    `;

    for (let i = 1; i <= totalPages; i++) {
      if (
        totalPages <= 5 ||
        i === 1 ||
        i === totalPages ||
        (i >= currentAdminPage - 1 && i <= currentAdminPage + 1)
      ) {
        const isCurrent = i === currentAdminPage;
        html += `
          <button type="button" class="pagination-number ${isCurrent ? "active" : ""}" aria-label="Halaman ${i}" ${isCurrent ? 'aria-current="page"' : ""} onclick="changeAdminPage(${i})">
            ${i}
          </button>
        `;
      } else if (i === currentAdminPage - 2 || i === currentAdminPage + 2) {
        html += `<span aria-hidden="true" style="padding: 0 4px; color: rgba(0, 0, 0, 0.5); font-weight: 500; font-size: 16px;">...</span>`;
      }
    }

    html += `
      <button type="button" class="pagination-arrow" aria-label="Halaman berikutnya" onclick="changeAdminPage(${currentAdminPage + 1})" ${currentAdminPage === totalPages ? "disabled" : ""}>
        <iconify-icon icon="mdi:chevron-right" aria-hidden="true" style="font-size: 14px; display: flex; align-items: center; justify-content: center;"></iconify-icon>
      </button>
    `;

    paginationContainer.innerHTML = html;
  }

  async function loadDashboardSummary(cachedData = null) {
    if (summaryCards) summaryCards.setAttribute("aria-busy", "true");

    try {
      if (!navigator.onLine) {
        showDashboardOffline();
        return;
      }

      const [dashSettled, bundleSettled] = await Promise.allSettled([
        getJson(`${API_BASE_URL}/api/admin/dashboard.php`),
        fetchTempatDanKulinerCached(),
      ]);

      const requestResults = [dashSettled, bundleSettled];
      const networkFailures = requestResults.filter(
        (result) => result.status === "rejected" && result.reason instanceof TypeError
      ).length;
      if (!navigator.onLine || networkFailures === requestResults.length) {
        showDashboardOffline();
        return;
      }

      hideDashboardOffline();
      let nextSummary = cachedData?.summary || null;
      let nextCulinary = Array.isArray(cachedData?.culinary) ? cachedData.culinary : null;

      if (dashSettled.status === "fulfilled") {
        const dashResult = dashSettled.value;
        if (!dashResult.status || !dashResult.data) {
          throw new Error(dashResult.message || "Data dashboard dari server tidak valid.");
        }
        nextSummary = dashResult.data;
        applySummaryData(nextSummary);
      } else {
        console.error("Gagal memuat ringkasan dashboard:", dashSettled.reason);
      }

      if (bundleSettled.status === "fulfilled") {
        const { tempat, kuliner } = bundleSettled.value;
        nextCulinary = mapTempatDanKuliner(tempat, kuliner);
        allKulinerData = nextCulinary;
        currentAdminPage = 1;
        renderCulinaryWithPagination();
      } else {
        console.error("Gagal memuat kartu kuliner:", bundleSettled.reason);
        if (!nextCulinary || nextCulinary.length === 0) {
          culinaryEmpty.hidden = false;
        }
      }

      if (nextSummary || nextCulinary) {
        writeDashboardCache({
          summary: nextSummary,
          culinary: nextCulinary,
        });
      }
    } finally {
      if (summaryCards) summaryCards.setAttribute("aria-busy", "false");
    }
  }

  if (authRetryButton) authRetryButton.addEventListener("click", checkAdminAccess);
  if (dashboardReloadButton) {
    dashboardReloadButton.addEventListener("click", () => window.location.reload());
  }

  window.addEventListener("offline", () => {
    if (adminApp && !adminApp.hidden) showDashboardOffline();
  });
  window.addEventListener("online", () => {
    if (adminApp && !adminApp.hidden) checkAdminAccess();
  });

  checkAdminAccess();
})();