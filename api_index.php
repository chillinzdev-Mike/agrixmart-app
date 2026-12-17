<?php
/**
 * Agrixmart mobile API  –  https://yoursite/api/index.php?r=<route>
 * Uses the SAME database, tables, pricing rules and Flutterwave flow as the website.
 * Drop this folder into the site root (next to index.php).
 */
require_once __DIR__ . '/../includes/functions.php';
require_once __DIR__ . '/../includes/flutterwave.php';
require_once __DIR__ . '/../includes/mailer.php';
if (session_status() === PHP_SESSION_ACTIVE) session_write_close(); // API is stateless

if (extension_loaded('zlib') && !ini_get('zlib.output_compression') && !headers_sent()) ob_start('ob_gzhandler'); // smaller, faster responses
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

// ───────────────────────── helpers ─────────────────────────
function jout(array $d, int $code = 200): void
{
    http_response_code($code);
    echo json_encode($d + ['ok' => $code < 400], JSON_UNESCAPED_UNICODE | JSON_PARTIAL_OUTPUT_ON_ERROR);
    exit;
}
function jerr(string $m, int $code = 400): void { jout(['error' => $m], $code); }
function jbody(): array
{
    $j = json_decode(file_get_contents('php://input') ?: '', true);
    return is_array($j) ? $j : [];
}
function abs_url($file, string $folder): ?string
{
    $u = upload_url($file, $folder);
    if ($u === '') return null;
    return preg_match('~^(https?:)?//~i', $u) ? $u : rtrim(SITE_URL, '/') . '/' . $u;
}
function abs_any($v): ?string
{
    $v = trim((string)$v);
    if ($v === '') return null;
    if (preg_match('~^(https?:)?//~i', $v)) return $v;
    return rtrim(SITE_URL, '/') . '/' . ltrim($v, '/');
}
function bearer(): ?string
{
    $h = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if (!$h && function_exists('getallheaders')) {
        foreach (getallheaders() as $k => $v) if (strtolower($k) === 'authorization') $h = $v;
    }
    if (preg_match('/Bearer\s+(\S+)/i', $h, $m)) return $m[1];
    return $_SERVER['HTTP_X_AUTH_TOKEN'] ?? null; // fallback for hosts that strip Authorization
}
function user_row(array $u): array
{
    return ['id' => (int)$u['id'], 'full_name' => $u['full_name'], 'email' => $u['email'], 'phone' => $u['phone'],
            'address' => $u['address'] ?? '', 'city' => $u['city'] ?? '', 'state' => $u['state'] ?? ''];
}
function auth_user(bool $required = true): ?array
{
    $t = bearer();
    if ($t) {
        $st = db()->prepare("SELECT u.* FROM api_tokens t JOIN users u ON u.id = t.user_id
                             WHERE t.token_hash = ? AND t.expires_at > NOW() AND u.is_active = 1");
        $st->execute([hash('sha256', $t)]);
        if ($u = $st->fetch()) {
            db()->prepare("UPDATE api_tokens SET last_used_at = NOW() WHERE token_hash = ?")->execute([hash('sha256', $t)]);
            return $u;
        }
    }
    if ($required) jerr('Please log in again.', 401);
    return null;
}
function issue_token(int $userId, string $device = ''): string
{
    $tok = bin2hex(random_bytes(32));
    db()->prepare("INSERT INTO api_tokens (user_id, token_hash, device, expires_at) VALUES (?,?,?, DATE_ADD(NOW(), INTERVAL 90 DAY))")
        ->execute([$userId, hash('sha256', $tok), mb_substr($device, 0, 120)]);
    db()->exec("DELETE FROM api_tokens WHERE expires_at < NOW()");
    return $tok;
}
function prod_row(array $p): array
{
    $gal = [];
    $extra = json_decode((string)($p['gallery'] ?? ''), true);
    if (is_array($extra)) foreach ($extra as $x) if (is_string($x) && $x !== '') { $u = abs_url(basename($x), 'products'); if ($u) $gal[] = $u; }
    return [
        'id' => (int)$p['id'], 'slug' => $p['slug'], 'name' => $p['name'],
        'description' => (string)($p['description'] ?? ''), 'type' => $p['product_type'],
        'price' => (float)$p['price'], 'old_price' => $p['old_price'] !== null ? (float)$p['old_price'] : null,
        'unit' => $p['unit'], 'stock' => (float)$p['stock_qty'], 'min_qty' => (float)$p['min_order_qty'],
        'image' => abs_url($p['image'] ?? '', 'products'), 'gallery' => array_values(array_unique($gal)),
        'featured' => (bool)$p['is_featured'],
        'category_name' => $p['category_name'] ?? null, 'category_slug' => $p['category_slug'] ?? null,
    ];
}
function cat_row(array $c): array
{
    return ['id' => (int)$c['id'], 'name' => $c['name'], 'slug' => $c['slug'],
            'image' => abs_url($c['image'] ?? '', 'categories'), 'group' => $c['product_group']];
}
function store_settings(): array
{
    return ['site_name' => setting('site_name', SITE_NAME), 'call_number' => setting('call_number', '+2349079445605'),
            'currency_symbol' => CURRENCY_SYMBOL, 'delivery_fee' => (float)setting('delivery_fee_flat', '1500')];
}
const P_SELECT = "SELECT p.*, c.name AS category_name, c.slug AS category_slug FROM products p LEFT JOIN categories c ON c.id = p.category_id";

// ───────────────────────── router ─────────────────────────
$route  = $_GET['r'] ?? '';
$method = $_SERVER['REQUEST_METHOD'];
$pdo    = db();

try {
switch ($route) {

case 'settings':
    jout(['settings' => store_settings()]);

case 'home':
    $slides = [];
    foreach ($pdo->query("SELECT * FROM hero_slides WHERE is_active = 1 ORDER BY sort_order ASC")->fetchAll() as $s) {
        $slides[] = ['title' => $s['title'], 'subtitle' => $s['subtitle'], 'price_label' => $s['price_label'],
            'bg_image' => abs_any($s['bg_image']), 'bg_color' => $s['bg_color'], 'overlay' => $s['overlay_gradient'],
            'btn_text' => $s['btn_text'], 'btn_link' => $s['btn_link'], 'btn_bg' => $s['btn_bg'], 'btn_color' => $s['btn_color'],
            'tag' => $s['tag'], 'deco_image' => abs_url($s['deco_image'] ?? '', 'hero'), 'big_number' => $s['big_number']];
    }
    $feat = $pdo->query(P_SELECT . " WHERE p.is_active = 1 ORDER BY p.is_featured DESC, p.created_at DESC LIMIT 20")->fetchAll();
    $cats = $pdo->query("SELECT * FROM categories WHERE is_active = 1 ORDER BY sort_order ASC")->fetchAll();
    jout(['slides' => $slides, 'featured' => array_map('prod_row', $feat), 'categories' => array_map('cat_row', $cats), 'settings' => store_settings()]);

case 'categories':
    $cats = $pdo->query("SELECT * FROM categories WHERE is_active = 1 ORDER BY sort_order ASC")->fetchAll();
    jout(['categories' => array_map('cat_row', $cats)]);

case 'products':
    $where = ['p.is_active = 1']; $args = [];
    $q = trim($_GET['q'] ?? '');
    if ($q !== '') { $where[] = '(p.name LIKE ? OR p.description LIKE ?)'; $args[] = "%$q%"; $args[] = "%$q%"; }
    if (($c = trim($_GET['category'] ?? '')) !== '') { $where[] = 'c.slug = ?'; $args[] = $c; }
    $type = $_GET['type'] ?? '';
    if ($type === 'raw' || $type === 'processed') { $where[] = 'p.product_type = ?'; $args[] = $type; }
    if (!empty($_GET['on_sale'])) $where[] = 'p.old_price IS NOT NULL AND p.old_price > p.price';
    $order = ($_GET['sort'] ?? '') === 'new' ? 'p.created_at DESC' : 'p.is_featured DESC, p.created_at DESC';
    $page = max(1, (int)($_GET['page'] ?? 1)); $per = 20; $off = ($page - 1) * $per;
    $st = $pdo->prepare(P_SELECT . " WHERE " . implode(' AND ', $where) . " ORDER BY $order LIMIT " . ($per + 1) . " OFFSET $off");
    $st->execute($args);
    $rows = $st->fetchAll();
    $more = count($rows) > $per;
    jout(['products' => array_map('prod_row', array_slice($rows, 0, $per)), 'page' => $page, 'has_more' => $more]);

case 'product':
    $st = $pdo->prepare(P_SELECT . " WHERE p.slug = ? AND p.is_active = 1");
    $st->execute([trim($_GET['slug'] ?? '')]);
    $p = $st->fetch();
    if (!$p) jerr('We could not find that product.', 404);
    $pdo->prepare("UPDATE products SET views = views + 1 WHERE id = ?")->execute([$p['id']]);
    $rel = $pdo->prepare(P_SELECT . " WHERE p.is_active = 1 AND p.id <> ? AND p.category_id <=> ? ORDER BY p.is_featured DESC, p.views DESC LIMIT 8");
    $rel->execute([$p['id'], $p['category_id']]);
    jout(['product' => prod_row($p), 'related' => array_map('prod_row', $rel->fetchAll())]);

case 'search':
    $q = trim($_GET['q'] ?? '');
    if ($q === '') {
        $pop = $pdo->query(P_SELECT . " WHERE p.is_active = 1 ORDER BY p.views DESC, p.created_at DESC LIMIT 8")->fetchAll();
        $cats = $pdo->query("SELECT * FROM categories WHERE is_active = 1 ORDER BY sort_order ASC LIMIT 10")->fetchAll();
        jout(['products' => array_map('prod_row', $pop), 'categories' => array_map('cat_row', $cats), 'popular' => true]);
    }
    $cs = $pdo->prepare("SELECT * FROM categories WHERE is_active = 1 AND name LIKE ? LIMIT 5"); $cs->execute(["%$q%"]);
    $ps = $pdo->prepare(P_SELECT . " WHERE p.is_active = 1 AND (p.name LIKE ? OR p.description LIKE ?) ORDER BY p.is_featured DESC, p.views DESC LIMIT 15");
    $ps->execute(["%$q%", "%$q%"]);
    jout(['products' => array_map('prod_row', $ps->fetchAll()), 'categories' => array_map('cat_row', $cs->fetchAll()), 'popular' => false]);

// Refresh prices/stock for the app's locally stored cart
case 'cart_sync':
    $ids = array_values(array_unique(array_map('intval', array_column(jbody()['items'] ?? [], 'product_id'))));
    if (!$ids) jout(['products' => []]);
    $in = implode(',', array_fill(0, count($ids), '?'));
    $st = $pdo->prepare(P_SELECT . " WHERE p.id IN ($in) AND p.is_active = 1");
    $st->execute($ids);
    jout(['products' => array_map('prod_row', $st->fetchAll())]);

// ───────────── accounts (same `users` table as the website) ─────────────
case 'register':
    if ($method !== 'POST') jerr('POST required', 405);
    $b = jbody();
    $name = trim($b['name'] ?? ''); $email = trim($b['email'] ?? ''); $phone = trim($b['phone'] ?? ''); $pass = (string)($b['password'] ?? '');
    if (!$name || !filter_var($email, FILTER_VALIDATE_EMAIL) || !$phone || strlen($pass) < 6)
        jerr('Please fill all fields correctly (password min 6 characters).');
    $chk = $pdo->prepare("SELECT id FROM users WHERE email = ?"); $chk->execute([$email]);
    if ($chk->fetch()) jerr('An account with this email already exists.', 409);
    $pdo->prepare("INSERT INTO users (full_name, email, phone, password_hash) VALUES (?,?,?,?)")
        ->execute([$name, $email, $phone, password_hash($pass, PASSWORD_DEFAULT)]);
    $uid = (int)$pdo->lastInsertId();
    $u = $pdo->prepare("SELECT * FROM users WHERE id = ?"); $u->execute([$uid]); $user = $u->fetch();
    unset($user['password_hash']);
    try { mail_welcome_user($user); } catch (Throwable $e) { error_log('welcome mail: ' . $e->getMessage()); }
    jout(['token' => issue_token($uid, $b['device'] ?? ''), 'user' => user_row($user)], 201);

case 'login':
    if ($method !== 'POST') jerr('POST required', 405);
    $b = jbody();
    $st = $pdo->prepare("SELECT * FROM users WHERE email = ? AND is_active = 1"); $st->execute([trim($b['email'] ?? '')]);
    $u = $st->fetch();
    if (!$u || !password_verify((string)($b['password'] ?? ''), $u['password_hash'])) { usleep(400000); jerr('Incorrect email or password.', 401); }
    jout(['token' => issue_token((int)$u['id'], $b['device'] ?? ''), 'user' => user_row($u)]);

case 'logout':
    if ($t = bearer()) $pdo->prepare("DELETE FROM api_tokens WHERE token_hash = ?")->execute([hash('sha256', $t)]);
    jout([]);

case 'me':
    jout(['user' => user_row(auth_user())]);

// App Store rule 5.1.1(v): apps that create accounts must let users delete them.
// Orders stay for accounting (orders.user_id becomes NULL via the foreign key).
case 'delete_account':
    if ($method !== 'POST') jerr('POST required', 405);
    $u = auth_user(); $b = jbody();
    if (!password_verify((string)($b['password'] ?? ''), $u['password_hash'])) jerr('Password is incorrect.', 403);
    $pdo->prepare("DELETE FROM api_tokens WHERE user_id = ?")->execute([$u['id']]);
    $pdo->prepare("DELETE FROM users WHERE id = ?")->execute([$u['id']]);
    jout([]);

case 'orders':
    $u = auth_user();
    $st = $pdo->prepare("SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC LIMIT 30"); $st->execute([$u['id']]);
    $orders = $st->fetchAll(); $items = [];
    if ($orders) {
        $ids = array_map(fn($o) => (int)$o['id'], $orders); $in = implode(',', array_fill(0, count($ids), '?'));
        $is = $pdo->prepare("SELECT order_id, product_name, quantity, unit_price, line_total FROM order_items WHERE order_id IN ($in) ORDER BY id");
        $is->execute($ids);
        foreach ($is->fetchAll() as $r) $items[$r['order_id']][] = ['name' => $r['product_name'], 'qty' => (float)$r['quantity'], 'unit_price' => (float)$r['unit_price'], 'line_total' => (float)$r['line_total']];
    }
    jout(['orders' => array_map(fn($o) => ['id' => (int)$o['id'], 'ref' => $o['order_ref'], 'subtotal' => (float)$o['subtotal'],
        'delivery_fee' => (float)$o['delivery_fee'], 'total' => (float)$o['total'], 'payment_status' => $o['payment_status'],
        'order_status' => $o['order_status'], 'created_at' => $o['created_at'], 'items' => $items[$o['id']] ?? []], $orders)]);

// Poll after the Flutterwave page closes (the website's flutterwave_callback.php does the verification)
case 'order_status':
    $st = $pdo->prepare("SELECT order_ref, total, payment_status, order_status FROM orders WHERE order_ref = ?");
    $st->execute([trim($_GET['ref'] ?? '')]);
    $o = $st->fetch();
    if (!$o) jerr('Order not found.', 404);
    jout(['order' => ['ref' => $o['order_ref'], 'total' => (float)$o['total'], 'payment_status' => $o['payment_status'], 'order_status' => $o['order_status']]]);

// ───────────── checkout: same rules as checkout.php, prices always taken from the DB ─────────────
case 'checkout':
    if ($method !== 'POST') jerr('POST required', 405);
    $b = jbody(); $user = auth_user(false);
    $name = trim($b['name'] ?? ''); $email = trim($b['email'] ?? ''); $phone = trim($b['phone'] ?? '');
    $address = trim($b['address'] ?? ''); $city = trim($b['city'] ?? ''); $state = trim($b['state'] ?? '');
    if (!$name || !filter_var($email, FILTER_VALIDATE_EMAIL) || !$phone || !$address)
        jerr('Please fill in all required fields with a valid email.');
    $req = [];
    foreach (($b['items'] ?? []) as $it) { $id = (int)($it['product_id'] ?? 0); if ($id > 0) $req[$id] = ($req[$id] ?? 0) + (float)($it['qty'] ?? 0); }
    if (!$req) jerr('Your cart is empty.');
    $ids = array_keys($req); $in = implode(',', array_fill(0, count($ids), '?'));
    $ps = $pdo->prepare("SELECT * FROM products WHERE id IN ($in) AND is_active = 1"); $ps->execute($ids);
    $lines = []; $subtotal = 0.0;
    foreach ($ps->fetchAll() as $p) {
        $stock = (float)$p['stock_qty']; $min = max(0.01, (float)$p['min_order_qty']);
        if ($stock <= 0) jerr($p['name'] . ' is out of stock. Please remove it from your cart.', 422);
        $qty = max($min, min($stock, $req[(int)$p['id']]));
        $lt = round($qty * (float)$p['price'], 2); $subtotal += $lt;
        $lines[] = ['p' => $p, 'qty' => $qty, 'lt' => $lt];
    }
    if (count($lines) !== count($ids)) jerr('Some items in your cart are no longer available.', 422);
    $deliveryFee = (float)setting('delivery_fee_flat', '1500'); $total = $subtotal + $deliveryFee;
    $orderRef = 'AGX-' . strtoupper(bin2hex(random_bytes(4))) . '-' . time();

    $pdo->beginTransaction();
    try {
        $pdo->prepare("INSERT INTO orders (order_ref, user_id, guest_name, guest_email, guest_phone, delivery_address, delivery_city, delivery_state, subtotal, delivery_fee, total, payment_method, payment_status, order_status)
                       VALUES (?,?,?,?,?,?,?,?,?,?,?,'flutterwave','pending','pending')")
            ->execute([$orderRef, $user['id'] ?? null, $name, $email, $phone, $address, $city, $state, $subtotal, $deliveryFee, $total]);
        $orderId = (int)$pdo->lastInsertId();
        $ins = $pdo->prepare("INSERT INTO order_items (order_id, product_id, seller_id, product_name, unit_price, quantity, line_total) VALUES (?,?,?,?,?,?,?)");
        foreach ($lines as $l) $ins->execute([$orderId, $l['p']['id'], $l['p']['seller_id'], $l['p']['name'], $l['p']['price'], $l['qty'], $l['lt']]);
        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack(); error_log('API checkout failed: ' . $e->getMessage());
        jerr('Something went wrong creating your order. Please try again.', 500);
    }
    $flw = Flutterwave::initializePayment(['order_ref' => $orderRef, 'total' => $total, 'email' => $email, 'phone' => $phone, 'name' => $name],
                                          rtrim(SITE_URL, '/') . '/flutterwave_callback.php');
    if (($flw['status'] ?? '') === 'success' && !empty($flw['data']['link'])) {
        $pdo->prepare("UPDATE orders SET flw_tx_ref = ? WHERE id = ?")->execute([$orderRef, $orderId]);
        try { mail_order_created($orderId); } catch (Throwable $e) { error_log('order mail: ' . $e->getMessage()); }
        jout(['order_ref' => $orderRef, 'total' => $total, 'payment_link' => $flw['data']['link']]);
    }
    error_log('Flutterwave init failed (API): ' . json_encode($flw));
    try {
        mail_admin_alert('Payment could not be started: ' . $orderRef, 'Flutterwave refused to open a payment page for a mobile-app customer. Check your API keys and Flutterwave status.',
            ['Order' => $orderRef, 'Customer' => $name, 'Email' => $email, 'Total' => money($total), 'Flutterwave said' => (string)($flw['message'] ?? 'no message')], 'admin_payment_init_failed');
    } catch (Throwable $e) {}
    jerr('Could not start payment right now. Please try again shortly.', 502);

default:
    jerr('Unknown route.', 404);
}
} catch (Throwable $e) {
    error_log('API error [' . $route . ']: ' . $e->getMessage());
    jerr('Something went wrong. Please try again.', 500);
}
