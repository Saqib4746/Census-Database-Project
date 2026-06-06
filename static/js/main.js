/* ══════════════════════════════════════════════════════════
   PAKISTAN CENSUS 2023 — Complete main.js
   Theme Toggle + Sort + Filter + Search + PDF/CSV Export
   ══════════════════════════════════════════════════════════ */

const COLORS = [
    '#00ff7f','#00d4ff','#7b2ff7','#ff2dfc','#ffdd00',
    '#ff6b35','#ff3860','#00e5ff','#36a2eb','#ff6384',
    '#4bc0c0','#ff9f40','#9966ff'
];
const inst = {};
let lastResult = { columns:[], rows:[], title:'' };
let curTable = '';
let curPage = 1;
let curSort = '';
let curDir = 'ASC';
let curSearch = '';
let curFilterCol = '';
let curFilterVal = '';
let totalPages = 1;
let columnInfo = [];
let enumValues = {};


// ═══════════════════════════════════════════════════════
// THEME TOGGLE
// ═══════════════════════════════════════════════════════

function toggleTheme() {
    const html = document.documentElement;
    const next = html.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
    html.setAttribute('data-theme', next);
    localStorage.setItem('theme', next);
    const icon = document.getElementById('themeIcon');
    if (icon) icon.className = next === 'dark' ? 'fas fa-moon' : 'fas fa-sun';
}

function toggleSidebar() {
    document.getElementById('sidebar')?.classList.toggle('open');
}


// ═══════════════════════════════════════════════════════
// HELPERS
// ═══════════════════════════════════════════════════════

function kill(id) { if (inst[id]) { inst[id].destroy(); delete inst[id]; } }

async function api(url) {
    try { const r = await fetch(url); return r.ok ? await r.json() : null; }
    catch { return null; }
}

function txtColor() {
    return getComputedStyle(document.body).getPropertyValue('--text-sec').trim() || '#888';
}

function gridColor() { return 'rgba(128,128,128,.15)'; }

function showToast(msg, type='info') {
    let t = document.getElementById('toast');
    if (!t) {
        t = document.createElement('div');
        t.id = 'toast';
        t.style.cssText = `position:fixed;bottom:30px;right:30px;padding:14px 24px;
            border-radius:10px;font-size:14px;font-weight:600;z-index:10000;
            transition:all .3s;transform:translateY(100px);opacity:0;
            background:var(--bg-card);color:var(--text);
            box-shadow:0 4px 20px rgba(0,0,0,.3);max-width:400px;`;
        document.body.appendChild(t);
    }
    t.style.borderLeft = type==='success' ? '4px solid #00ff7f'
        : type==='error' ? '4px solid #ff3860' : '4px solid #00d4ff';
    t.textContent = msg;
    t.style.transform = 'translateY(0)'; t.style.opacity = '1';
    setTimeout(() => { t.style.transform='translateY(100px)'; t.style.opacity='0'; }, 3000);
}


// ═══════════════════════════════════════════════════════
// CHART BUILDERS
// ═══════════════════════════════════════════════════════

function doughnut(id, labels, data) {
    kill(id);
    const ctx = document.getElementById(id); if (!ctx) return;
    inst[id] = new Chart(ctx, {
        type:'doughnut',
        data:{ labels, datasets:[{ data,
            backgroundColor:COLORS.slice(0,labels.length),
            borderColor:getComputedStyle(document.body).getPropertyValue('--bg3').trim(),
            borderWidth:2, hoverOffset:6 }]},
        options:{ responsive:true, maintainAspectRatio:true, cutout:'52%',
            plugins:{ legend:{ position:'bottom',
                labels:{ color:txtColor(), font:{size:11}, padding:10, usePointStyle:true }}}}
    });
}

function bar(id, labels, data, label, horiz=false) {
    kill(id);
    const ctx = document.getElementById(id); if (!ctx) return;
    inst[id] = new Chart(ctx, {
        type:'bar',
        data:{ labels, datasets:[{ label, data,
            backgroundColor:COLORS.slice(0,labels.length).map(c=>c+'88'),
            borderColor:COLORS.slice(0,labels.length),
            borderWidth:1.5, borderRadius:5, borderSkipped:false }]},
        options:{ indexAxis:horiz?'y':'x', responsive:true, maintainAspectRatio:true,
            plugins:{ legend:{ labels:{ color:txtColor() }}},
            scales:{ x:{ ticks:{color:txtColor(),font:{size:10}}, grid:{color:gridColor()}},
                     y:{ ticks:{color:txtColor(),font:{size:10}}, grid:{color:gridColor()}}}}
    });
}

function polar(id, labels, data) {
    kill(id);
    const ctx = document.getElementById(id); if (!ctx) return;
    inst[id] = new Chart(ctx, {
        type:'polarArea',
        data:{ labels, datasets:[{ data,
            backgroundColor:COLORS.slice(0,labels.length).map(c=>c+'80'),
            borderColor:COLORS.slice(0,labels.length), borderWidth:1 }]},
        options:{ responsive:true, maintainAspectRatio:true,
            plugins:{ legend:{ position:'bottom',
                labels:{ color:txtColor(), font:{size:10}, usePointStyle:true }}},
            scales:{ r:{ ticks:{color:txtColor(), backdropColor:'transparent'},
                         grid:{color:gridColor()}}}}
    });
}


// ═══════════════════════════════════════════════════════
// DASHBOARD CHARTS
// ═══════════════════════════════════════════════════════

async function loadDashboardCharts() {
    const [g,r,e,l,edu,emp] = await Promise.all([
        api('/api/stats/gender'), api('/api/stats/religion'),
        api('/api/stats/ethnic'), api('/api/stats/language'),
        api('/api/stats/education'), api('/api/stats/employment')
    ]);
    if (g) doughnut('genderChart', g.map(d=>d.gender), g.map(d=>d.count));
    if (r) doughnut('religionChart', r.map(d=>d.religion), r.map(d=>d.count));
    if (e) doughnut('ethnicChart', e.map(d=>d.ethnic_group), e.map(d=>d.count));
    if (l) bar('languageChart', l.map(d=>d.mother_tongue), l.map(d=>d.count), 'Speakers');
    if (edu) doughnut('educationChart', edu.map(d=>d.education_level), edu.map(d=>d.count));
    if (emp) bar('employmentChart', emp.map(d=>d.employment_status), emp.map(d=>d.count), 'Count', true);
}

async function loadProvinceTable() {
    const data = await api('/api/stats/province');
    const tbody = document.getElementById('provinceTableBody');
    if (!data || !tbody) return;
    tbody.innerHTML = data.map(p => `<tr>
        <td><strong>${p.province_name}</strong></td>
        <td>${p.region}</td>
        <td>${Number(p.population).toLocaleString()}</td>
        <td>${Number(p.urban_population).toLocaleString()}</td>
        <td>${Number(p.rural_population).toLocaleString()}</td>
        <td>${p.literacy_rate}%</td>
        <td>${p.growth_rate}%</td>
    </tr>`).join('');
}


// ═══════════════════════════════════════════════════════
// ANALYTICS CHARTS
// ═══════════════════════════════════════════════════════

async function loadAnalyticsCharts() {
    const [p,i,ur,h,v,dt,a] = await Promise.all([
        api('/api/stats/province'), api('/api/stats/income'),
        api('/api/stats/urban_rural'), api('/api/stats/health'),
        api('/api/stats/vaccination'), api('/api/stats/district_type'),
        api('/api/stats/age')
    ]);
    if (p) bar('provinceChart', p.map(d=>d.province_name), p.map(d=>Number(d.population)), 'Population');
    if (i) doughnut('incomeChart', i.map(d=>d.income_bracket), i.map(d=>d.count));
    if (ur) doughnut('urbanRuralChart', ur.map(d=>d.area_type), ur.map(d=>Number(d.population)));
    if (h) bar('healthChart', h.map(d=>d.chronic_disease), h.map(d=>d.count), 'Cases', true);
    if (v) polar('vaccinationChart', v.map(d=>d.covid_vaccination), v.map(d=>d.count));
    if (dt) doughnut('districtTypeChart', dt.map(d=>d.district_type), dt.map(d=>d.count));
    if (a) bar('ageChart', a.map(d=>d.age_group), a.map(d=>d.count), 'Population');
}


// ═══════════════════════════════════════════════════════
// TABLE VIEWER (with SORT, FILTER, SEARCH)
// ═══════════════════════════════════════════════════════

function resetAndLoad() {
    curPage = 1;
    curSort = '';
    curDir = 'ASC';
    curSearch = '';
    curFilterCol = '';
    curFilterVal = '';

    const gs = document.getElementById('globalSearch');
    const fc = document.getElementById('filterColumn');
    const fv = document.getElementById('filterValue');
    const fvt = document.getElementById('filterValueText');
    if (gs) gs.value = '';
    if (fc) fc.value = '';
    if (fv) { fv.value = ''; fv.style.display = 'none'; }
    if (fvt) { fvt.value = ''; fvt.style.display = 'none'; }

    const af = document.getElementById('activeFilters');
    if (af) af.style.display = 'none';

    loadTableData();
}

async function loadTableData(page) {
    const sel = document.getElementById('tableSelect');
    if (!sel || !sel.value) return;
    curTable = sel.value;
    curPage = page || curPage || 1;

    const container = document.getElementById('tableContainer');
    const spinner = document.getElementById('loadingSpinner');
    const pagBar = document.getElementById('paginationBar');
    const info = document.getElementById('tableInfo');
    const expBar = document.getElementById('exportBar');
    const filterBar = document.getElementById('filterBar');

    if (spinner) spinner.style.display = 'block';
    if (container) container.innerHTML = '';

    // Build URL with all params
    let url = `/api/table/${curTable}?page=${curPage}&per_page=50`;
    if (curSort) url += `&sort=${curSort}&dir=${curDir}`;
    if (curSearch) url += `&search=${encodeURIComponent(curSearch)}`;
    if (curFilterCol && curFilterVal) url += `&filter_col=${curFilterCol}&filter_val=${encodeURIComponent(curFilterVal)}`;

    const d = await api(url);
    if (spinner) spinner.style.display = 'none';

    if (!d || d.error) {
        container.innerHTML = `<div class="result-error">
            <i class="fas fa-triangle-exclamation"></i> ${d?.error || 'Failed to load'}</div>`;
        return;
    }

    lastResult = { columns: d.columns, rows: d.rows, title: curTable };
    totalPages = d.total_pages;
    columnInfo = d.column_info || [];
    enumValues = d.enum_values || {};

    // Show filter bar
    if (filterBar) filterBar.style.display = 'flex';

    // Populate filter column dropdown
    const fc = document.getElementById('filterColumn');
    if (fc && fc.options.length <= 1) {
        d.columns.forEach(c => {
            const opt = document.createElement('option');
            opt.value = c;
            opt.textContent = c.replace(/_/g, ' ').replace(/\b\w/g, l => l.toUpperCase());
            fc.appendChild(opt);
        });
    }

    // Info badge
    if (info) {
        info.innerHTML = `<strong>${d.total.toLocaleString()}</strong> records found | 
            Page ${d.page} of ${d.total_pages}`;
    }

    // Export bar
    if (expBar) expBar.style.display = 'flex';

    // Update active filters display
    updateActiveFilters();

    // ✅ Build sortable table
    let html = '<div style="overflow-x:auto;"><table class="data-table"><thead><tr>';
    d.columns.forEach(col => {
        const isActive = col === curSort;
        const arrow = isActive ? (curDir === 'ASC' ? '▲' : '▼') : '⇅';
        const cls = isActive ? 'sort-icon active' : 'sort-icon';
        html += `<th class="sortable" onclick="sortBy('${col}')">
            ${col.replace(/_/g,' ')}
            <span class="${cls}">${arrow}</span>
        </th>`;
    });
    html += '</tr></thead><tbody>';

    if (d.rows.length === 0) {
        html += `<tr><td colspan="${d.columns.length}" style="text-align:center;padding:30px;color:var(--text-dim);">
            <i class="fas fa-search"></i> No records found matching your criteria
        </td></tr>`;
    } else {
        d.rows.forEach(row => {
            html += '<tr>';
            d.columns.forEach(col => {
                let v = row[col];
                if (v === null || v === undefined) v = '<span style="opacity:.3">NULL</span>';
                // Highlight search term
                else if (curSearch) {
                    const regex = new RegExp(`(${escapeRegex(curSearch)})`, 'gi');
                    v = String(v).replace(regex, '<mark style="background:#ffdd00;color:#000;border-radius:2px;padding:0 2px;">$1</mark>');
                }
                html += `<td>${v}</td>`;
            });
            html += '</tr>';
        });
    }
    html += '</tbody></table></div>';
    container.innerHTML = html;

    // Pagination
    if (pagBar) {
        pagBar.style.display = 'flex';
        document.getElementById('pageInfo').textContent =
            `Page ${d.page} of ${d.total_pages} (${d.total.toLocaleString()} total)`;
    }
}

function escapeRegex(str) {
    return str.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}


// ═══════════════════════════════════════════════════════
// SORTING
// ═══════════════════════════════════════════════════════

function sortBy(col) {
    if (curSort === col) {
        curDir = curDir === 'ASC' ? 'DESC' : 'ASC';
    } else {
        curSort = col;
        curDir = 'ASC';
    }
    curPage = 1;
    loadTableData();
}


// ═══════════════════════════════════════════════════════
// FILTERING
// ═══════════════════════════════════════════════════════

function loadFilterValues() {
    const fc = document.getElementById('filterColumn');
    const fv = document.getElementById('filterValue');
    const fvt = document.getElementById('filterValueText');

    if (!fc || !fc.value) {
        if (fv) fv.style.display = 'none';
        if (fvt) fvt.style.display = 'none';
        return;
    }

    const col = fc.value;

    // Check if this column has ENUM values
    if (enumValues[col] && enumValues[col].length > 0) {
        // Show dropdown
        if (fv) {
            fv.innerHTML = '<option value="">-- All values --</option>';
            enumValues[col].forEach(v => {
                const opt = document.createElement('option');
                opt.value = v;
                opt.textContent = v;
                fv.appendChild(opt);
            });
            fv.style.display = 'inline-block';
        }
        if (fvt) fvt.style.display = 'none';
    } else {
        // Show text input
        if (fvt) fvt.style.display = 'inline-block';
        if (fv) fv.style.display = 'none';
    }
}

function applyFilters() {
    const gs = document.getElementById('globalSearch');
    const fc = document.getElementById('filterColumn');
    const fv = document.getElementById('filterValue');
    const fvt = document.getElementById('filterValueText');

    curSearch = gs ? gs.value.trim() : '';
    curFilterCol = fc ? fc.value : '';

    if (fv && fv.style.display !== 'none' && fv.value) {
        curFilterVal = fv.value;
    } else if (fvt && fvt.style.display !== 'none' && fvt.value.trim()) {
        curFilterVal = fvt.value.trim();
    } else {
        curFilterVal = '';
    }

    curPage = 1;
    loadTableData();
}

function clearFilters() {
    curSearch = '';
    curFilterCol = '';
    curFilterVal = '';
    curSort = '';
    curDir = 'ASC';
    curPage = 1;

    const gs = document.getElementById('globalSearch');
    const fc = document.getElementById('filterColumn');
    const fv = document.getElementById('filterValue');
    const fvt = document.getElementById('filterValueText');
    if (gs) gs.value = '';
    if (fc) fc.value = '';
    if (fv) { fv.value = ''; fv.style.display = 'none'; }
    if (fvt) { fvt.value = ''; fvt.style.display = 'none'; }

    loadTableData();
}

function updateActiveFilters() {
    const af = document.getElementById('activeFilters');
    const tags = document.getElementById('filterTags');
    if (!af || !tags) return;

    let html = '';
    let hasFilters = false;

    if (curSearch) {
        html += `<span class="filter-tag"><i class="fas fa-search"></i> Search: "${curSearch}"</span>`;
        hasFilters = true;
    }
    if (curFilterCol && curFilterVal) {
        html += `<span class="filter-tag"><i class="fas fa-filter"></i> ${curFilterCol.replace(/_/g,' ')}: "${curFilterVal}"</span>`;
        hasFilters = true;
    }
    if (curSort) {
        html += `<span class="filter-tag"><i class="fas fa-sort"></i> Sort: ${curSort.replace(/_/g,' ')} ${curDir}</span>`;
        hasFilters = true;
    }

    tags.innerHTML = html;
    af.style.display = hasFilters ? 'flex' : 'none';
}


// ═══════════════════════════════════════════════════════
// PAGINATION
// ═══════════════════════════════════════════════════════

function nextPage() { if (curPage < totalPages) loadTableData(curPage + 1); }
function prevPage() { if (curPage > 1) loadTableData(curPage - 1); }
function goToPage(p) {
    if (p === 'last') loadTableData(totalPages);
    else loadTableData(p);
}


// ═══════════════════════════════════════════════════════
// QUERY RUNNER
// ═══════════════════════════════════════════════════════

const PRESETS = {
    1: `SELECT province_name, region, population_2023,
       male_population, female_population,
       urban_population, rural_population,
       literacy_rate, growth_rate
FROM Provinces ORDER BY population_2023 DESC;`,
    2: `SELECT gender, COUNT(*) AS count,
       ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM Individuals),2) AS pct
FROM Individuals GROUP BY gender ORDER BY count DESC;`,
    3: `SELECT religion, COUNT(*) AS count,
       ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM Individuals),2) AS pct
FROM Individuals GROUP BY religion ORDER BY count DESC;`,
    4: `SELECT ethnic_group, COUNT(*) AS count,
       ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM Individuals),2) AS pct
FROM Individuals GROUP BY ethnic_group ORDER BY count DESC;`,
    5: `SELECT mother_tongue, COUNT(*) AS speakers,
       ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM Individuals),2) AS pct
FROM Individuals GROUP BY mother_tongue ORDER BY speakers DESC LIMIT 15;`,
    6: `SELECT education_level, COUNT(*) AS count,
       ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM Education_Records),2) AS pct
FROM Education_Records GROUP BY education_level ORDER BY count DESC;`,
    7: `SELECT employment_status, COUNT(*) AS count,
       ROUND(AVG(monthly_income_pkr),2) AS avg_income_pkr,
       SUM(CASE WHEN is_overseas_worker=1 THEN 1 ELSE 0 END) AS overseas
FROM Employment_Records GROUP BY employment_status ORDER BY count DESC;`,
    8: `SELECT health_card, COUNT(*) AS count,
       ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM Health_Records),2) AS pct
FROM Health_Records GROUP BY health_card ORDER BY count DESC;`,
    9: `SELECT house_type, structure_type, COUNT(*) AS households,
       ROUND(AVG(monthly_income_pkr),2) AS avg_income,
       SUM(has_internet) AS internet, SUM(has_gas) AS gas
FROM Households GROUP BY house_type, structure_type ORDER BY households DESC LIMIT 20;`,
    10: `SELECT covid_vaccination, covid_vaccine_brand, COUNT(*) AS count
FROM Health_Records GROUP BY covid_vaccination, covid_vaccine_brand ORDER BY count DESC;`,
    11: `SELECT district_name, district_type, population_2023, literacy_rate, growth_rate
FROM Districts WHERE population_2023 IS NOT NULL ORDER BY population_2023 DESC LIMIT 15;`,
    12: `SELECT government_program, COUNT(*) AS households,
       ROUND(AVG(monthly_income_pkr),2) AS avg_income,
       ROUND(AVG(bisp_amount_quarterly),2) AS avg_bisp
FROM Households WHERE government_program != 'None' GROUP BY government_program;`
};

function loadPreset(n) {
    const ed = document.getElementById('queryInput');
    if (ed && PRESETS[n]) { ed.value = PRESETS[n]; updateLineNums(); }
}

async function runQuery() {
    const ed = document.getElementById('queryInput');
    const res = document.getElementById('queryResults');
    const ld = document.getElementById('queryLoading');
    const sql = ed.value.trim();
    if (!sql) { res.innerHTML = '<div class="result-error">Enter a query</div>'; return; }

    ld.style.display = 'block'; res.innerHTML = '';
    const t0 = performance.now();
    const r = await fetch('/api/query', {
        method:'POST', headers:{'Content-Type':'application/json'},
        body: JSON.stringify({query:sql})
    });
    const ms = ((performance.now()-t0)/1000).toFixed(3);
    ld.style.display = 'none';
    const d = await r.json();

    if (d.error) { res.innerHTML = `<div class="result-error"><i class="fas fa-triangle-exclamation"></i> ${d.error}</div>`; return; }
    if (d.message) { res.innerHTML = `<div class="result-ok"><i class="fas fa-circle-check"></i> ${d.message}</div>`; return; }

    lastResult = { columns:d.columns, rows:d.rows, title:'Query Result' };

    let html = `<div class="export-bar" style="margin-bottom:12px;">
        <strong style="color:var(--accent);flex:1;">
            <i class="fas fa-circle-check"></i> ${d.count} rows in ${ms}s
        </strong>
        <div class="export-group">
            <label class="export-label">PDF:</label>
            <button class="btn-pdf btn-sm" onclick="exportQueryFullPDF()"><i class="fas fa-file-pdf"></i> Full</button>
            <button class="btn-pdf-summary btn-sm" onclick="exportQuerySummaryPDF()"><i class="fas fa-star"></i> Summary</button>
        </div>
        <div class="export-group">
            <label class="export-label">CSV:</label>
            <button class="btn-csv btn-sm" onclick="exportQueryFullCSV()"><i class="fas fa-file-csv"></i> Full</button>
            <button class="btn-csv-summary btn-sm" onclick="exportQuerySummaryCSV()"><i class="fas fa-star"></i> Summary</button>
        </div>
    </div>
    <div class="table-container"><table class="data-table"><thead><tr>`;

    d.columns.forEach(c => html += `<th>${c}</th>`);
    html += '</tr></thead><tbody>';
    d.rows.forEach(row => {
        html += '<tr>';
        d.columns.forEach(c => {
            let v = row[c];
            if (v===null||v===undefined) v='<span style="opacity:.3">NULL</span>';
            else if (typeof v==='number') v=v.toLocaleString();
            html += `<td>${v}</td>`;
        });
        html += '</tr>';
    });
    html += '</tbody></table></div>';
    res.innerHTML = html;
}

function clearQuery() {
    const ed = document.getElementById('queryInput');
    if (ed) { ed.value=''; updateLineNums(); }
    document.getElementById('queryResults').innerHTML =
        '<div class="empty-state"><i class="fas fa-terminal"></i><h3>Ready</h3><p>Write a query and execute.</p></div>';
}

function formatQuery() {
    const ed = document.getElementById('queryInput'); if (!ed) return;
    const kws = ['SELECT','FROM','WHERE','JOIN','LEFT JOIN','RIGHT JOIN','INNER JOIN',
        'GROUP BY','ORDER BY','HAVING','LIMIT','UNION','ON','AND','OR','CASE','WHEN','THEN','ELSE','END'];
    let sql = ed.value;
    kws.forEach(k => sql = sql.replace(new RegExp('\\b'+k+'\\b','gi'), '\n'+k.toUpperCase()));
    ed.value = sql.replace(/^\n/,'').replace(/\n{3,}/g,'\n\n');
    updateLineNums();
}

function updateLineNums() {
    const ed = document.getElementById('queryInput');
    const ln = document.getElementById('lineNums');
    if (!ed||!ln) return;
    ln.textContent = [...Array(ed.value.split('\n').length).keys()].map(i=>i+1).join('\n');
}

function syncScroll() {
    const ed = document.getElementById('queryInput');
    const ln = document.getElementById('lineNums');
    if (ed&&ln) ln.scrollTop = ed.scrollTop;
}

function handleTab(e) {
    if (e.key!=='Tab') return;
    e.preventDefault();
    const ed = e.target, s = ed.selectionStart;
    ed.value = ed.value.slice(0,s)+'    '+ed.value.slice(ed.selectionEnd);
    ed.selectionStart = ed.selectionEnd = s+4;
    updateLineNums();
}


// ═══════════════════════════════════════════════════════
// REPORTS
// ═══════════════════════════════════════════════════════

const RSQL = {
    population: `SELECT gender, religion, ethnic_group, COUNT(*) AS count, ROUND(AVG(age),1) AS avg_age
        FROM Individuals GROUP BY gender, religion, ethnic_group ORDER BY count DESC LIMIT 100`,
    province: `SELECT province_name, region, capital, population_2023,
        male_population, female_population, urban_population, rural_population,
        total_households, literacy_rate, growth_rate
        FROM Provinces ORDER BY population_2023 DESC`,
    education: `SELECT education_level, literacy_status, medium_of_instruction, institution_type,
        COUNT(*) AS count FROM Education_Records
        GROUP BY education_level, literacy_status, medium_of_instruction, institution_type
        ORDER BY count DESC LIMIT 100`,
    employment: `SELECT employment_status, occupation_category, sector, COUNT(*) AS count,
        ROUND(AVG(monthly_income_pkr),2) AS avg_income,
        SUM(is_overseas_worker) AS overseas FROM Employment_Records
        GROUP BY employment_status, occupation_category, sector ORDER BY count DESC LIMIT 100`,
    health: `SELECT health_card, chronic_disease, covid_vaccination,
        COUNT(*) AS count, SUM(epi_vaccination_complete) AS epi_complete
        FROM Health_Records GROUP BY health_card, chronic_disease, covid_vaccination
        ORDER BY count DESC LIMIT 100`,
    household: `SELECT house_type, structure_type, government_program, COUNT(*) AS households,
        ROUND(AVG(monthly_income_pkr),2) AS avg_income,
        SUM(has_electricity) AS electricity, SUM(has_internet) AS internet
        FROM Households GROUP BY house_type, structure_type, government_program
        ORDER BY households DESC LIMIT 100`
};

async function genReport(type) {
    const out = document.getElementById('reportOutput');
    const ld = document.getElementById('reportLoading');
    const act = document.getElementById('reportActions');
    const ttl = document.getElementById('reportTitle');

    out.innerHTML = '';
    if (ld) ld.style.display = 'block';
    if (act) act.style.display = 'none';

    const r = await fetch('/api/query', {
        method:'POST', headers:{'Content-Type':'application/json'},
        body: JSON.stringify({query:RSQL[type]})
    });
    if (ld) ld.style.display = 'none';
    const d = await r.json();

    if (d.error) { out.innerHTML = `<div class="result-error">${d.error}</div>`; return; }

    lastResult = { columns:d.columns, rows:d.rows,
        title: type.charAt(0).toUpperCase()+type.slice(1)+' Report' };

    if (act) act.style.display = 'flex';
    if (ttl) ttl.textContent = `📄 ${lastResult.title} — ${d.count} records`;

    let html = '<div class="table-container"><table class="data-table"><thead><tr>';
    d.columns.forEach(c => html += `<th>${c.replace(/_/g,' ')}</th>`);
    html += '</tr></thead><tbody>';
    d.rows.forEach(row => {
        html += '<tr>';
        d.columns.forEach(c => {
            let v = row[c];
            if (v===null||v===undefined) v='-';
            else if (typeof v==='number') v=v.toLocaleString();
            html += `<td>${v}</td>`;
        });
        html += '</tr>';
    });
    html += '</tbody></table></div>';
    out.innerHTML = html;
}


// ═══════════════════════════════════════════════════════
// PDF & CSV EXPORT FUNCTIONS
// ═══════════════════════════════════════════════════════

async function dlFile(endpoint, payload, hint) {
    try {
        showToast('⏳ Generating file…', 'info');
        const r = await fetch(endpoint, {
            method:'POST', headers:{'Content-Type':'application/json'},
            body: JSON.stringify(payload)
        });
        if (!r.ok) { const e=await r.json(); showToast('Error: '+(e.error||'Failed'),'error'); return; }
        const blob = await r.blob();
        const a = document.createElement('a');
        a.href = URL.createObjectURL(blob); a.download = hint;
        a.click(); URL.revokeObjectURL(a.href);
        showToast('✅ Download started!', 'success');
    } catch(e) { showToast('Error: '+e.message, 'error'); }
}

// Table exports
function exportTableFullPDF()    { dlFile('/api/export/pdf/full', {title:lastResult.title,subtitle:'Full Data Export',columns:lastResult.columns,rows:lastResult.rows}, `PBS_FULL_${lastResult.title}_${Date.now()}.pdf`); }
function exportTableSummaryPDF() { dlFile('/api/export/pdf/summary', {title:lastResult.title,subtitle:'Key Columns Summary',columns:lastResult.columns,rows:lastResult.rows}, `PBS_SUMMARY_${lastResult.title}_${Date.now()}.pdf`); }
function exportTableFullCSV()    { dlFile('/api/export/csv', {title:lastResult.title,columns:lastResult.columns,rows:lastResult.rows}, `PBS_FULL_${lastResult.title}_${Date.now()}.csv`); }
function exportTableSummaryCSV() { dlFile('/api/export/csv/summary', {title:lastResult.title,columns:lastResult.columns,rows:lastResult.rows}, `PBS_SUMMARY_${lastResult.title}_${Date.now()}.csv`); }

// Query exports
function exportQueryFullPDF()    { dlFile('/api/export/pdf/full', {title:'Query Result',subtitle:'Custom SQL Query Output',columns:lastResult.columns,rows:lastResult.rows}, `PBS_Query_Full_${Date.now()}.pdf`); }
function exportQuerySummaryPDF() { dlFile('/api/export/pdf/summary', {title:'Query Result',subtitle:'Query Summary',columns:lastResult.columns,rows:lastResult.rows}, `PBS_Query_Summary_${Date.now()}.pdf`); }
function exportQueryFullCSV()    { dlFile('/api/export/csv', {title:'Query_Result',columns:lastResult.columns,rows:lastResult.rows}, `PBS_Query_Full_${Date.now()}.csv`); }
function exportQuerySummaryCSV() { dlFile('/api/export/csv/summary', {title:'Query_Result',columns:lastResult.columns,rows:lastResult.rows}, `PBS_Query_Summary_${Date.now()}.csv`); }

// Report exports
function exportReportFullPDF()    { dlFile('/api/export/pdf/full', {title:lastResult.title,subtitle:'Complete Census Report',columns:lastResult.columns,rows:lastResult.rows}, `PBS_Report_Full_${Date.now()}.pdf`); }
function exportReportSummaryPDF() { dlFile('/api/export/pdf/summary', {title:lastResult.title,subtitle:'Executive Summary',columns:lastResult.columns,rows:lastResult.rows}, `PBS_Report_Summary_${Date.now()}.pdf`); }
function exportReportFullCSV()    { dlFile('/api/export/csv', {title:lastResult.title,columns:lastResult.columns,rows:lastResult.rows}, `PBS_Report_Full_${Date.now()}.csv`); }
function exportReportSummaryCSV() { dlFile('/api/export/csv/summary', {title:lastResult.title,columns:lastResult.columns,rows:lastResult.rows}, `PBS_Report_Summary_${Date.now()}.csv`); }

// Dashboard exports
async function exportDashboardFullPDF() {
    const d = await api('/api/stats/province');
    if (d) dlFile('/api/export/pdf/full', {title:'Dashboard',subtitle:'Province Overview',columns:Object.keys(d[0]),rows:d}, `PBS_Dashboard_Full_${Date.now()}.pdf`);
}
async function exportDashboardSummaryPDF() {
    const d = await api('/api/stats/province');
    if (d) dlFile('/api/export/pdf/summary', {title:'Provinces',subtitle:'Key Statistics',columns:Object.keys(d[0]),rows:d}, `PBS_Dashboard_Summary_${Date.now()}.pdf`);
}
async function exportProvinceFullPDF() {
    const d = await api('/api/stats/province');
    if (d) dlFile('/api/export/pdf/full', {title:'Provinces',subtitle:'PBS 2023 Official Data',columns:Object.keys(d[0]),rows:d}, `PBS_Province_Full_${Date.now()}.pdf`);
}
async function exportProvinceSummaryPDF() {
    const d = await api('/api/stats/province');
    if (d) dlFile('/api/export/pdf/summary', {title:'Provinces',subtitle:'Province Summary',columns:Object.keys(d[0]),rows:d}, `PBS_Province_Summary_${Date.now()}.pdf`);
}
async function exportAnalyticsFullPDF() {
    const d = await api('/api/stats/province');
    if (d) dlFile('/api/export/pdf/full', {title:'Analytics',subtitle:'Complete Analysis',columns:Object.keys(d[0]),rows:d}, `PBS_Analytics_Full_${Date.now()}.pdf`);
}
async function exportAnalyticsSummaryPDF() {
    const d = await api('/api/stats/province');
    if (d) dlFile('/api/export/pdf/summary', {title:'Provinces',subtitle:'Analytics Summary',columns:Object.keys(d[0]),rows:d}, `PBS_Analytics_Summary_${Date.now()}.pdf`);
}

// ═══════════════════════════════════════════════════════
// MISSING DASHBOARD/PROVINCE/ANALYTICS CSV EXPORTS
// ═══════════════════════════════════════════════════════

async function exportProvinceFullCSV() {
    const d = await api('/api/stats/province');
    if (d && d.length) {
        dlFile('/api/export/csv',
            { title: 'Provinces', columns: Object.keys(d[0]), rows: d },
            `PBS_Province_Full_${Date.now()}.csv`);
    } else {
        showToast('No data available', 'error');
    }
}

async function exportProvinceSummaryCSV() {
    const d = await api('/api/stats/province');
    if (d && d.length) {
        dlFile('/api/export/csv/summary',
            { title: 'Provinces', columns: Object.keys(d[0]), rows: d },
            `PBS_Province_Summary_${Date.now()}.csv`);
    } else {
        showToast('No data available', 'error');
    }
}

async function exportAnalyticsFullCSV() {
    const d = await api('/api/stats/province');
    if (d && d.length) {
        dlFile('/api/export/csv',
            { title: 'Analytics', columns: Object.keys(d[0]), rows: d },
            `PBS_Analytics_Full_${Date.now()}.csv`);
    } else {
        showToast('No data available', 'error');
    }
}

async function exportAnalyticsSummaryCSV() {
    const d = await api('/api/stats/province');
    if (d && d.length) {
        dlFile('/api/export/csv/summary',
            { title: 'Provinces', columns: Object.keys(d[0]), rows: d },
            `PBS_Analytics_Summary_${Date.now()}.csv`);
    } else {
        showToast('No data available', 'error');
    }
}