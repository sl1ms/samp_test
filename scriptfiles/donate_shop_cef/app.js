const shopCatalog = {
    categories: [
        { slug: "offers", title: "Акции" },
        { slug: "starter-pack", title: "Набор новичков" },
        { slug: "cases", title: "Кейсы" },
        { slug: "transport", title: "Транспорт" },
        { slug: "vip", title: "Вип" },
        { slug: "services", title: "Услуги" }
    ],
    products: [
        { id: 101, category: "offers", title: "Весенний бонус", description: "Промо-пакет на пополнение с увеличенным бонусом к валюте магазина.", price: 699, oldPrice: 999, badge: "-30%" },
        { id: 102, category: "offers", title: "Моментальная акция", description: "Разовая акция с бонусной валютой и скидкой на ходовые позиции магазина.", price: 899, oldPrice: 1199, badge: "-25%" },
        { id: 201, category: "starter-pack", title: "Набор новичка", description: "Стартовый комплект: донат-валюта, кейс, Silver VIP и сервисный пакет.", price: 1299, oldPrice: 1699, badge: "HIT" },
        { id: 301, category: "cases", title: "Street Case", description: "Бюджетный кейс с шансом на валюту, VIP и сервисные награды.", price: 399, oldPrice: 0, badge: "" },
        { id: 302, category: "cases", title: "Legend Case", description: "Премиальный кейс с шансом на транспорт и расширенные призы.", price: 799, oldPrice: 0, badge: "TOP" },
        { id: 401, category: "transport", title: "Sultan RS", description: "Спортивный автомобиль с моментальной выдачей в личный транспорт.", price: 2199, oldPrice: 0, badge: "" },
        { id: 402, category: "transport", title: "NRG-500", description: "Лёгкий и быстрый мотоцикл для мобильного старта на сервере.", price: 2499, oldPrice: 0, badge: "NEW" },
        { id: 501, category: "vip", title: "Silver VIP 30 дней", description: "Базовые VIP-привилегии, бонус к ежедневной награде и отдельный чат.", price: 599, oldPrice: 0, badge: "" },
        { id: 502, category: "vip", title: "Gold VIP 30 дней", description: "Расширенные VIP-привилегии, бонус к зарплате и приоритетные команды.", price: 999, oldPrice: 0, badge: "BEST" },
        { id: 601, category: "services", title: "Смена ника", description: "Разовая смена игрового ника без обращения к администрации.", price: 249, oldPrice: 0, badge: "" },
        { id: 602, category: "services", title: "Сброс наказаний", description: "Сервис для очистки части служебных ограничений и предупреждений.", price: 349, oldPrice: 0, badge: "" },
        { id: 603, category: "services", title: "Доп. слот аксессуаров", description: "Открывает ещё один слот аксессуаров для персонажа.", price: 449, oldPrice: 0, badge: "" }
    ]
};

const shopState = {
    playerName: "PreviewPlayer",
    balance: 2500,
    activeCategory: "offers"
};

const domRefs = {
    balanceValue: document.getElementById("balanceValue"),
    playerNameValue: document.getElementById("playerNameValue"),
    categoryTabs: document.getElementById("categoryTabs"),
    productGrid: document.getElementById("productGrid"),
    closeButton: document.getElementById("closeButton"),
    toast: document.getElementById("toast"),
    bridgeModeBadge: document.getElementById("bridgeModeBadge")
};

function CreateMockBridge() {
    return {
        mode: "preview",
        on() {},
        emit() {},
        hide() {},
        focus() {}
    };
}

function CreateExternalBridge(rawBridge, mode) {
    return {
        mode,
        on: rawBridge.on ? rawBridge.on.bind(rawBridge) : () => {},
        emit: rawBridge.emit ? rawBridge.emit.bind(rawBridge) : () => {},
        hide: rawBridge.hide ? rawBridge.hide.bind(rawBridge) : () => {},
        focus: rawBridge.focus ? rawBridge.focus.bind(rawBridge) : (rawBridge.set_focus ? rawBridge.set_focus.bind(rawBridge) : () => {})
    };
}

function ResolveBridge() {
    if (window.yapj) {
        return CreateExternalBridge(window.yapj, "yapj");
    }

    if (window.cef) {
        return CreateExternalBridge(window.cef, "cef");
    }

    return CreateMockBridge();
}

const bridge = ResolveBridge();

function FormatPrice(price) {
    return `${price} DC`;
}

function ShowToast(message, isSuccess) {
    domRefs.toast.textContent = message;
    domRefs.toast.className = `toast is-visible ${isSuccess ? "is-success" : "is-error"}`;

    window.clearTimeout(ShowToast.timerId);
    ShowToast.timerId = window.setTimeout(() => {
        domRefs.toast.className = "toast";
    }, 2400);
}

function RenderHeader() {
    domRefs.playerNameValue.textContent = shopState.playerName;
    domRefs.balanceValue.textContent = FormatPrice(shopState.balance);
    domRefs.bridgeModeBadge.textContent = bridge.mode.toUpperCase();
}

function RenderTabs() {
    domRefs.categoryTabs.innerHTML = shopCatalog.categories.map((category) => `
        <button
            type="button"
            class="tab-button ${category.slug === shopState.activeCategory ? "is-active" : ""}"
            data-category="${category.slug}"
        >
            ${category.title}
        </button>
    `).join("");

    domRefs.categoryTabs.querySelectorAll("[data-category]").forEach((buttonElement) => {
        buttonElement.addEventListener("click", () => {
            shopState.activeCategory = buttonElement.dataset.category;
            RenderTabs();
            RenderProducts();
        });
    });
}

function BuildProductCard(product) {
    const isAvailable = shopState.balance >= product.price;

    return `
        <article class="product-card">
            <div class="product-top">
                ${product.badge ? `<span class="product-badge">${product.badge}</span>` : ""}
                <div>
                    <h3 class="product-title">${product.title}</h3>
                    <p class="product-description">${product.description}</p>
                </div>
            </div>

            <div>
                <div class="product-meta">
                    <div class="product-price-box">
                        <span class="product-price">${FormatPrice(product.price)}</span>
                        ${product.oldPrice ? `<span class="product-old-price">${FormatPrice(product.oldPrice)}</span>` : ""}
                    </div>
                    <span class="product-meta">${product.id}</span>
                </div>

                <button
                    class="buy-button"
                    type="button"
                    data-product-id="${product.id}"
                    ${isAvailable ? "" : "disabled"}
                >
                    ${isAvailable ? "Купить" : "Недостаточно DC"}
                </button>
            </div>
        </article>
    `;
}

function RenderProducts() {
    const visibleProducts = shopCatalog.products.filter((product) => product.category === shopState.activeCategory);

    domRefs.productGrid.innerHTML = visibleProducts.map(BuildProductCard).join("");

    domRefs.productGrid.querySelectorAll("[data-product-id]").forEach((buttonElement) => {
        buttonElement.addEventListener("click", () => {
            RequestPurchase(Number(buttonElement.dataset.productId));
        });
    });
}

function ApplyServerState(payloadJson) {
    try {
        const payload = JSON.parse(payloadJson);

        if (typeof payload.playerName === "string") {
            shopState.playerName = payload.playerName;
        }

        if (typeof payload.balance === "number") {
            shopState.balance = payload.balance;
        }

        RenderHeader();
        RenderProducts();
    } catch (error) {
        ShowToast("Ошибка разбора state payload.", false);
    }
}

function ApplyServerResponse(payloadJson) {
    try {
        const payload = JSON.parse(payloadJson);

        if (typeof payload.balance === "number") {
            shopState.balance = payload.balance;
        }

        RenderHeader();
        RenderProducts();
        ShowToast(payload.message || "Операция завершена.", Boolean(payload.success));
    } catch (error) {
        ShowToast("Ошибка разбора response payload.", false);
    }
}

function RequestPurchase(productId) {
    const product = shopCatalog.products.find((productItem) => productItem.id === productId);

    if (!product) {
        ShowToast("Товар не найден.", false);
        return;
    }

    if (bridge.mode === "preview") {
        if (shopState.balance < product.price) {
            ShowToast("Недостаточно донат-валюты.", false);
            return;
        }

        shopState.balance -= product.price;
        RenderHeader();
        RenderProducts();
        ShowToast(`Покупка: ${product.title}`, true);
        return;
    }

    bridge.emit("donate:shop:purchase", String(productId));
}

function BindBridgeEvents() {
    bridge.on("donate:shop:state", ApplyServerState);
    bridge.on("donate:shop:response", ApplyServerResponse);
}

function BindControls() {
    domRefs.closeButton.addEventListener("click", () => {
        if (bridge.mode === "preview") {
            ShowToast("Кнопка закрытия ожидает клиентский YAPJ/CEF.", true);
            return;
        }

        bridge.emit("donate:shop:close", "1");
        bridge.hide(true);
    });
}

function Initialize() {
    RenderHeader();
    RenderTabs();
    RenderProducts();
    BindBridgeEvents();
    BindControls();
}

Initialize();
