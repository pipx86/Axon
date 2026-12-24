const featureNames = {
  practice:'Практика', album:'Альбом', progress:'Прогресс', stamp:'Оборот марки',
  eye:'Секретный выпуск', night:'Включили ночь', sound:'Включили звук', compare:'Было / Стало',
  review:'По этапам', history:'Повтор итогов', weekly:'Итоги недели', graph:'График и рекорды', settings:'Звук и оформление',
};

function memoryTitle(task) {
  return task === 1 ? 'Память · Порт' : 'Память · Перрон';
}

function deviceLabel(row) {
  const os = {ios:'iOS', android:'Android', windows:'Windows', mac:'macOS', other:'Другая ОС'};
  const browsers = {safari:'Safari', chrome:'Chrome', firefox:'Firefox', edge:'Edge', other:'Другой браузер'};
  const widths = {small:'до 360 px', phone:'360–599 px', wide:'от 600 px'};
  return `${os[row.os]} · ${browsers[row.browser]} · ${widths[row.width]}`;
}

function renderPanels(data, build = 0) {
  // Resolve the edition before aggregating: task numbers can change between builds.
  let latest = 0, selected = false;
  for (const {stats} of data.visits) {
    if (!stats) continue;
    latest = Math.max(latest, stats.build);
    if (stats.build === build) selected = true;
  }
  if (!build || !selected) build = latest;
  const report = pilotReport(data, Date.now(), build);
  const {all, days, returns, builds} = report;
  const root = document.getElementById('insights');

  function node(tag, text, cls) {
    const item = document.createElement(tag);
    if (text != null) item.textContent = text;
    if (cls) item.className = cls;
    return item;
  }
  const note = text => node('p', text, 'note');
  const empty = text => node('p', text, 'empty');
  const percent = new Intl.NumberFormat('ru-RU', {style:'percent', maximumFractionDigits:1});
  const share = (n, base) => base ? percent.format(n / base) : '—';
  const ratio = (n, base) => base ? `${n} из ${base} · ${share(n, base)}` : '—';
  const sum = (rows, key) => rows.reduce((total, row) => total + row[key], 0);

  const style = node('style', `
    #insights { --hair:1px solid #13182252; font-variant-numeric:tabular-nums; overflow-wrap:anywhere }
    #insights .edition { display:flex; flex-wrap:wrap; align-items:center; gap:10px 24px; padding:14px 0; border-block:2px solid var(--ink) }
    #insights label { display:flex; gap:10px; align-items:center; max-width:100%; margin:0 }
    #insights select { min-width:0; max-width:100%; min-height:44px; padding:6px 12px; border:2px solid var(--blue); border-radius:4px; background:var(--cream); color:var(--blue); font:inherit; cursor:pointer }
    #insights .edition p { flex:1 1 270px; margin:0 }
    #insights h2 { margin:28px 0 12px }
    #insights h3 { margin:26px 0 12px; padding-top:12px; border-top:2px solid; font:700 1.28rem/1.1 Georgia,serif; letter-spacing:-.02em }
    #insights h4 { margin:0; font-size:1rem; line-height:1.3 }
    #insights .note { color:#404450 }
    #insights .empty { border-left:5px solid var(--orange); padding:10px 14px; background:#13182208 }
    #insights dl { display:grid; grid-template-columns:repeat(4,minmax(0,1fr)); gap:14px; margin:0 }
    #insights dt { font-size:.8rem; line-height:1.25 }
    #insights dd { margin:4px 0 0; font-size:1rem; font-weight:750; line-height:1.18 }
    #insights .lead { padding:18px 14px; background:var(--blue); color:var(--cream); border-bottom:5px solid var(--orange); margin-bottom:12px }
    #insights .lead dd { font-size:clamp(1.15rem,2.4vw,1.55rem); letter-spacing:-.035em }
    #insights .week { display:grid; grid-template-columns:repeat(7,minmax(0,1fr)); margin:12px 0 0; text-align:center; font-size:.78rem }
    #insights .week b { display:block; font-size:.9rem; color:var(--blue) }
    #insights .week time { display:block; padding:6px 0; font:bold .75rem monospace }
    #insights .week div:last-child time { background:var(--ink); color:var(--cream) }
    #insights .bars { height:110px; display:flex; justify-content:center; align-items:end; gap:2px; margin-top:6px; border-bottom:2px solid var(--ink); background:linear-gradient(#13182216 1px,transparent 1px) 0 0/100% 25% }
    #insights .bars i { width:27%; max-width:30px; background:var(--blue) }
    #insights .bars i:last-child { background:var(--orange) }
    #insights .legend { display:flex; flex-wrap:wrap; gap:6px 18px; font-size:.83rem }
    #insights .legend span::before { content:''; display:inline-block; width:.7em; height:.7em; margin-right:6px; background:var(--blue) }
    #insights .legend span:last-child::before { background:var(--orange) }
    #insights table { font-size:.89rem; table-layout:fixed }
    #insights th, #insights td { border-bottom:var(--hair); text-align:right; padding:9px 0 9px 6px }
    #insights th:first-child { width:49%; text-align:left; padding-left:0 }
    #insights thead th { font-size:.72rem }
    #insights tbody th { font:600 1em/1.35 system-ui,sans-serif; text-transform:none; letter-spacing:0 }
    #insights th small { display:block; font-weight:400 }
    #insights progress { display:block; width:94%; height:7px; margin-top:4px; accent-color:var(--blue) }
    #insights .entry { padding:14px 0; border-top:var(--hair) }
    #insights .entry dl { margin-top:10px }
    #insights .entry p { margin:8px 0 0 }
    #insights .tag { margin:18px 0 8px }
    #insights .excess { color:#922e0a; font-weight:700 }
    @media (max-width:760px) {
      #insights dl { grid-template-columns:repeat(2,minmax(0,1fr)) }
      #insights .week time { font-size:.68rem }
      #insights thead th { font-size:.68rem; letter-spacing:0 }
      #insights table { font-size:.84rem }
      #insights th:first-child { width:46% }
    }
  `);

  function metrics(pairs, cls) {
    const list = node('dl', null, cls);
    for (const [label, value] of pairs) {
      const pair = node('div');
      pair.append(node('dt', label), node('dd', value));
      list.append(pair);
    }
    return list;
  }

  function table(title, columns, rows) {
    const grid = node('table');
    grid.setAttribute('aria-label', title);
    const head = grid.createTHead().insertRow();
    for (const text of columns) {
      const col = node('th', text);
      col.scope = 'col';
      head.append(col);
    }
    const body = grid.createTBody();
    for (const [label, ...values] of rows) {
      const row = body.insertRow();
      const name = node('th');
      name.scope = 'row';
      name.append(label);
      row.append(name);
      for (const value of values) row.insertCell().textContent = value;
    }
    return grid;
  }

  const edition = node('div', null, 'edition');
  if (builds.length) {
    const label = node('label', 'Сборка');
    const select = node('select');
    for (let i = builds.length - 1; i >= 0; i--) {
      const option = node('option', `№ ${builds[i]}`);
      option.value = builds[i];
      option.selected = builds[i] === build;
      select.append(option);
    }
    select.onchange = () => {
      drawReport(Number(select.value));
      root.querySelector('select')?.focus({preventScroll:true});
    };
    label.append(select);
    edition.append(label, note(`С данными этой сборки: ${all.extended} из ${all.readers} читателей. Визиты и возвраты — по всем сборкам.`));
  } else {
    edition.append(note('Данных по сборкам пока нет. Визиты и возвраты считаются и без них.'));
  }

  function panel(key, title) {
    const section = node('section');
    section.dataset.panel = key;
    section.append(node('h2', title));
    return section;
  }

  function week() {
    const chart = node('div', null, 'week');
    const peak = Math.max(1, ...days.map(d => d.sessions));
    for (const {day, readers, sessions} of days) {
      const column = node('div');
      column.setAttribute('role', 'img');
      column.setAttribute('aria-label', `${day}, читателей: ${readers}, визитов: ${sessions}`);
      const bars = node('div', null, 'bars');
      for (const value of [readers, sessions]) {
        const bar = node('i');
        bar.style.height = `${100 * value / peak}%`;
        if (value) bar.style.minHeight = '2px';
        bars.append(bar);
      }
      const date = node('time', `${day.slice(8)}.${day.slice(5, 7)}`);
      date.dateTime = day;
      column.append(node('b', readers), node('span', sessions), bars, date);
      chart.append(column);
    }
    return chart;
  }

  function reach(label, users) {
    const name = node('span', label);
    const bar = node('progress');
    bar.max = all.extended;
    bar.value = users;
    bar.setAttribute('aria-hidden', 'true');
    name.append(bar);
    return name;
  }

  function overview() {
    const view = panel('overview', 'Аудитория');
    view.append(metrics([
      ['Читатели', all.readers], ['Визиты', all.sessions],
      ['На экране', all.sessions ? duration(all.ms) : '—'],
      ['Средний визит', all.sessions ? duration(all.ms / all.sessions) : '—'],
    ], 'lead'));
    if (!all.sessions) view.append(empty('Измеренных визитов по личным приглашениям пока нет.'));
    else view.append(note('Один читатель — одно приглашение с визитом. Время на экране — сумма времени видимой вкладки.'));
    const legend = node('div', null, 'legend');
    legend.append(node('span', 'Читатели'), node('span', 'Визиты'));
    view.append(node('h3', 'Семь дней · UTC'), note('Дата по началу визита. Сегодняшний день ещё идёт.'), legend, week());
    if (!all.extended) {
      view.append(empty('Этапы выпуска и использование функций появятся после визита со статистикой.'));
      return view;
    }
    const steps = ['Есть статистика', 'Начали внимание', 'Закончили внимание', 'Закончили память', 'Закончили логику'];
    view.append(node('h3', 'Выпуск дня'),
      note(`Доли от всех читателей со статистикой сборки (${all.extended}). На каждом этапе считаем читателя один раз, независимо от предыдущих этапов.`),
      table('Охват этапов выпуска', ['Этап', 'Читали', 'Доля'], steps.map((step, i) => {
        const users = all.funnel[i];
        return [reach(step, users), users, share(users, all.extended)];
      })));
    view.append(node('h3', 'Функции журнала'));
    if (!Object.keys(all.features).length) {
      view.append(empty('Открытий и включений пока не отмечено.'));
      return view;
    }
    const features = Object.entries(featureNames).map(([code, name]) => {
      const {users, hits} = all.features[code] || {users:0, hits:0};
      return [reach(name, users), users, hits];
    });
    view.append(note(`Полоса — охват среди читателей со статистикой (${all.extended}). Считаем все открытия и включения, в том числе повторные.`),
      table('Использование функций', ['Функция', 'Людей', 'Раз'], features));
    return view;
  }

  function retention() {
    const view = panel('retention', 'Возвраты');
    view.append(note('D0 — день первого записанного визита. Возврат — хотя бы один визит именно в указанный день, не обязательно подряд. Границы суток — по UTC.'));
    if (!all.readers) {
      view.append(empty('Сначала нужен хотя бы один визит.'));
      return view;
    }
    for (const {day, eligible, returned} of returns) {
      const entry = node('div', null, 'entry');
      entry.append(node('h4', `D${day} · ${day === 1 ? 'на следующий день' : `через ${day} ${day === 3 ? 'дня' : 'дней'}`}`),
        metrics([['Вернулись', `${returned} из ${eligible}`], ['Доля', share(returned, eligible)],
          ['День завершён', eligible], ['Ещё рано', all.readers - eligible]]));
      if (!eligible) entry.append(note(`Ни у кого ещё не закончился день D${day}.`));
      view.append(entry);
    }
    view.append(note('В знаменателе только читатели, у которых этот день полностью прошёл. Если день ещё идёт или не наступил, читатель исключён и из числа вернувшихся. Приглашения без визитов не учитываем.'));
    return view;
  }

  // Positional IDs follow the investigation lists in cases.dart and Motif in album.dart.
  const cases = [
    ['Кому нужен ранний кофе?', 'Вошёл ли паром?', 'Где ошибка почты?', 'Как проверить подкормку?', 'Какой снимок первый?', 'Три свидетеля?', 'На чём успеешь?'],
    ['Где доля брака выше?', 'Какие часы спешат?', 'Пара разных цветов?', 'Кто второй слева?'],
    ['Кто на радаре?', 'Где оригинал?', 'Кто точнее?', 'Где ловить вагонетку?'],
  ];
  const motifs = [
    ['Маяк', 'направление луча', 'полосы на башне'],
    ['Парусник', 'форма большого паруса', 'иллюминаторы'],
    ['Воздушный шар', 'узор на шаре', 'звезда или месяц'],
    ['Мельница', 'положение лопастей', 'форма двери'],
    ['Ракета', 'иллюминаторы', 'кольца планеты'],
    ['Паровоз', 'колёса', 'окна кабины'],
    ['Кит', 'струи фонтана', 'пасть'],
    ['Сатурн', 'наклон колец', 'спутники'],
    ['Канатная дорога', 'кабины', 'солнце или месяц'],
    ['Спутник', 'столбцы на панели', 'лампы на корпусе'],
    ['Вулкан', 'дым или лава', 'потоки на склоне'],
    ['Палатка', 'вход', 'звёзды слева'],
    ['Замок', 'верх башен', 'окна над воротами'],
    ['Фотоаппарат', 'крышка объектива', 'кнопка спуска'],
    ['Сова', 'положение крыльев', 'глаза'],
  ];

  function stageRow(stage) {
    const {track, level, task, starts, ends, users, finishers, correct, total, seconds} = stage;
    const row = node('div', null, 'entry');
    let title = track === 'focus' ? 'Внимание' : memoryTitle(task);
    if (track === 'logic') {
      const name = task === 0 ? 'Куда поставить броню?' : cases[level - 1][task - 1] || `Задача № ${task}`;
      title = `Логика · ${name}`;
    }
    row.append(node('h4', title), metrics([
      ['Стартов', starts], ['Завершений', ends], ['Верно', ratio(correct, total)], ['Всего времени', duration(seconds * 1000)],
    ]), note(`Читатели: начали — ${users}, завершили — ${finishers}.`));
    if (starts !== ends) {
      const text = starts > ends ? `Стартов без завершения: ${starts - ends}` : `Завершений сверх стартов: ${ends - starts}`;
      row.append(node('p', text, 'note excess'));
    }
    return row;
  }

  function stampRow({motif, detail, seen, misses}) {
    const [name, large, small] = motifs[motif];
    const label = node('span', name);
    label.append(node('small', detail === 'large' ? `Крупная · ${large}` : `Мелкая · ${small}`));
    return [label, seen, `${misses} · ${share(misses, seen)}`];
  }

  function tasks() {
    const view = panel('tasks', 'Задания');
    if (!all.stages.length && !all.stamps.length) {
      view.append(empty('Пока нет записей о заданиях и подменах марок.'));
      return view;
    }
    if (all.stages.length) {
      view.append(metrics([
        ['Стартов', sum(all.stages, 'starts')], ['Завершений', sum(all.stages, 'ends')],
        ['Из них в практике', sum(all.stages.filter(row => row.mode === 'practice'), 'ends')],
        ['Всего времени', duration(sum(all.stages, 'seconds') * 1000)],
      ], 'lead'), note('Считаем и повторные попытки. Старты без завершения — разница счётчиков, не число ушедших читателей. Старт и завершение могут попасть в разные визиты.'));
    }
    const order = {focus:1, memory:2, logic:3};
    for (const [mode, title] of [['day', 'Выпуск дня'], ['practice', 'Практика']]) {
      for (const level of [1, 2, 3]) {
        const matches = row => row.mode === mode && row.level === level;
        const stages = all.stages.filter(matches);
        const stamps = all.stamps.filter(matches);
        if (!stages.length && !stamps.length) continue;
        const heading = `${title} · уровень ${level}`;
        view.append(node('h3', heading));
        stages.sort((a, b) => order[a.track] - order[b.track] || a.task - b.task);
        for (const stage of stages) view.append(stageRow(stage));
        if (stamps.length) {
          stamps.sort((a, b) => a.motif - b.motif || a.detail.localeCompare(b.detail));
          view.append(node('h4', 'Подмены марок', 'tag'),
            table(`${heading} · подмены марок`, ['Марка и деталь', 'Показов', 'Ошибки'], stamps.map(stampRow)));
        }
      }
    }
    if (!all.stamps.length) view.append(empty('Показов подмен пока нет.'));
    return view;
  }

  function tech() {
    const view = panel('tech', 'Техника');
    if (!all.tech.length) {
      view.append(empty('Пока нет визитов с техническими замерами.'));
      return view;
    }
    function readings({sessions, load, loads, errors, slow, frames}, cls) {
      return metrics([
        ['Визиты', sessions], ['Загрузка в среднем', loads ? `${Math.round(load / loads)} мс` : '—'],
        ['Интервалы > 50 мс', ratio(slow, frames)], ['Ошибки', errors],
      ], cls);
    }
    const total = {};
    for (const key of ['sessions', 'load', 'loads', 'errors', 'slow', 'frames']) total[key] = sum(all.tech, key);
    view.append(readings(total, 'lead'),
      note(`Замеров загрузки: ${total.loads}. В среднем учтены только ненулевые замеры. Ошибки считаются по событиям, не по читателям.`),
      note('После нажатий измеряем короткие серии интервалов между кадрами. Показываем, сколько интервалов длиннее 50 мс. Это не FPS игры. Прочерк — нет замеров.'),
      node('h3', 'ОС · браузер · ширина окна'));
    for (const row of all.tech) {
      const entry = node('div', null, 'entry');
      entry.append(node('h4', deviceLabel(row)),
        readings(row), note(`Замеров загрузки: ${row.loads}`));
      view.append(entry);
    }
    return view;
  }

  root.replaceChildren(style, edition, overview(), retention(), tasks(), tech());
  return report;
}
