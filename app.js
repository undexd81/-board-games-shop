'use strict';
// Учебный снимок seed.sql: все связи order_items имеют составной ключ (orderId, gameId).
const employees = [
  {id:1,name:'Алиса Зайцева'}, {id:2,name:'Борис Фомин'},
  {id:3,name:'Виктория Тарасова'}, {id:4,name:'Глеб Романов'}, {id:5,name:'Дарья Сидорова'}
];
const orders = [
  {id:2,employeeId:2,status:'выдан',issuedAt:'01.12.2026 00:00',total:4825},
  {id:15,employeeId:5,status:'выдан',issuedAt:'03.11.2026 03:00',total:2675},
  {id:14,employeeId:4,status:'выдан',issuedAt:'03.11.2026 02:00',total:7650},
  {id:13,employeeId:3,status:'выдан',issuedAt:'03.11.2026 01:00',total:4850},
  {id:12,employeeId:2,status:'выдан',issuedAt:'03.11.2026 00:00',total:2300},
  {id:11,employeeId:1,status:'выдан',issuedAt:'02.11.2026 23:00',total:6525},
  {id:10,employeeId:5,status:'выдан',issuedAt:'02.11.2026 22:00',total:4100},
  {id:9,employeeId:4,status:'выдан',issuedAt:'02.11.2026 21:00',total:1925},
  {id:8,employeeId:3,status:'выдан',issuedAt:'02.11.2026 20:00',total:5400},
  {id:7,employeeId:2,status:'выдан',issuedAt:'02.11.2026 19:00',total:3350},
  {id:18,employeeId:3,status:'создан',issuedAt:null,total:3050},
  {id:19,employeeId:4,status:'создан',issuedAt:null,total:6350}
];
const games = [
  {id:18,title:'Гонки по пустыне',price:3050,stock:30,reserved:1},
  {id:19,title:'Кафе на углу',price:3175,stock:30,reserved:2},
  {id:20,title:'Зимняя экспедиция',price:3300,stock:30,reserved:0}
];
const orderItems = [
  {orderId:18,gameId:18,quantity:1,unitPrice:3050},
  {orderId:19,gameId:19,quantity:2,unitPrice:3175}
];
const $ = id => document.getElementById(id);
const money = n => `${new Intl.NumberFormat('ru-RU').format(n)} ₽`;
const available = game => game.stock - game.reserved;
const byId = (items, id) => items.find(item => item.id === Number(id));
const orderSelect = $('order'), gameSelect = $('game'), quantityInput = $('quantity');
function renderOrders() {
  const query = $('search').value.trim().toLocaleLowerCase('ru').replace(/^№\s*/, '');
  const filtered = orders.filter(order => {
    const name = byId(employees, order.employeeId)?.name || '';
    return `${order.id} ${name}`.toLocaleLowerCase('ru').includes(query);
  });
  const body = $('orders-body'); body.replaceChildren();
  for (const order of filtered) {
    const tr = document.createElement('tr');
    const cells = [`№ ${order.id}`, byId(employees, order.employeeId)?.name || '—', order.issuedAt || '—', money(order.total), order.status === 'выдан' ? 'Выдан' : 'Создан · можно выбрать'];
    cells.forEach((value, index) => {
      const cell = document.createElement(index === 0 ? 'th' : 'td');
      if (index === 0) cell.scope = 'row';
      if (index === 4) { const span = document.createElement('span'); span.className = 'badge'; span.textContent = value; cell.append(span); }
      else cell.textContent = value;
      tr.append(cell);
    });
    body.append(tr);
  }
  $('count').textContent = filtered.length;
  $('empty').hidden = filtered.length !== 0;
}
function refreshOptions() {
  const oldOrder = orderSelect.value || '18';
  const oldGame = gameSelect.value || '20';
  orderSelect.replaceChildren(new Option('Выберите заказ', ''));
  orders.filter(o => o.status === 'создан').forEach(o => orderSelect.add(new Option(`№ ${o.id} · Создан · ${money(o.total)}`, String(o.id))));
  gameSelect.replaceChildren(new Option('Выберите игру', ''));
  games.forEach(g => gameSelect.add(new Option(`№ ${g.id} · ${g.title} · доступно ${available(g)} шт.`, String(g.id))));
  orderSelect.value = oldOrder; gameSelect.value = oldGame;
}
function renderSelection() {
  const order = byId(orders, orderSelect.value), game = byId(games, gameSelect.value);
  const selection = $('selection'); selection.replaceChildren();
  const title = document.createElement('span'); title.textContent = 'Выбрано для добавления'; selection.append(title);
  const strong = document.createElement('strong'); strong.textContent = order && game ? `Заказ № ${order.id} + «${game.title}»` : 'Выберите заказ и игру'; selection.append(strong);
  if (game) { const small = document.createElement('small'); small.textContent = `${quantityInput.value || '—'} шт. × ${money(game.price)} · доступно ${available(game)} шт.`; selection.append(small); }
}
function clearErrors() {
  for (const id of ['order','game','quantity']) { $(`${id}-error`).textContent = ''; $(id).removeAttribute('aria-invalid'); }
}
function error(id, message) { $(`${id}-error`).textContent = message; $(id).setAttribute('aria-invalid','true'); }
$('search').addEventListener('input',renderOrders);
$('reset-search').addEventListener('click',() => { $('search').value=''; renderOrders(); $('search').focus(); });
[orderSelect,gameSelect,quantityInput].forEach(el => el.addEventListener('input',renderSelection));
$('add-form').addEventListener('submit', event => {
  event.preventDefault(); clearErrors(); $('result').textContent = '';
  const order = byId(orders,orderSelect.value), game = byId(games,gameSelect.value);
  const quantity = Number(quantityInput.value);
  let invalid = false;
  if (!order || order.status !== 'создан') { error('order','Выберите существующий созданный заказ.'); invalid = true; }
  if (!game) { error('game','Выберите существующую игру.'); invalid = true; }
  if (!quantityInput.value || !Number.isSafeInteger(quantity) || quantity < 1) { error('quantity','Введите целое количество не меньше 1.'); invalid = true; }
  if (order && game && orderItems.some(i => i.orderId === order.id && i.gameId === game.id)) { error('game','Эта игра уже есть в заказе. Выберите другую игру или заказ.'); invalid = true; }
  if (game && Number.isSafeInteger(quantity) && quantity > available(game)) { error('quantity',`Доступно только ${available(game)} шт. Уменьшите количество.`); invalid = true; }
  if (invalid) return;
  // Все проверки завершены до любого изменения данных.
  orderItems.push({orderId:order.id, gameId:game.id, quantity, unitPrice:game.price});
  game.reserved += quantity;
  order.total = orderItems.filter(i => i.orderId === order.id).reduce((sum,i) => sum + i.quantity*i.unitPrice,0);
  renderOrders(); refreshOptions(); renderSelection();
  $('result').textContent = `В заказ № ${order.id} добавлено: «${game.title}», ${quantity} шт. Сумма заказа — ${money(order.total)}. Доступно игры: ${available(game)} шт.`;
});
refreshOptions(); renderOrders(); renderSelection();
