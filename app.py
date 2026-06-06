from flask import Flask, render_template, request, jsonify, send_file
from database import Database
from io import BytesIO
from datetime import datetime
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import inch, mm
from reportlab.platypus import (SimpleDocTemplate, Table, TableStyle,
                                Paragraph, Spacer, PageBreak)
from reportlab.lib.enums import TA_CENTER, TA_LEFT

app = Flask(__name__)
db = Database()


# ════════════════════════════════════════════════════════
# IMPORTANT COLUMNS DEFINITIONS (for Summary PDF)
# ════════════════════════════════════════════════════════

IMPORTANT_COLUMNS = {
    'Provinces': ['province_name','region','capital','population_2023','literacy_rate','growth_rate'],
    'Divisions': ['division_name','division_code','headquarters','population_2023'],
    'Districts': ['district_name','district_type','headquarters','population_2023','literacy_rate'],
    'Census_Zones': ['zone_code','zone_name','zone_type','population','households','is_urban'],
    'Households': ['household_code','house_type','structure_type','household_size','monthly_income_pkr','income_source','has_electricity','has_internet'],
    'Individuals': ['individual_code','first_name','last_name','age','gender','religion','ethnic_group','mother_tongue','marital_status'],
    'Education_Records': ['individual_id','literacy_status','education_level','institution_type','is_currently_enrolled','medium_of_instruction'],
    'Employment_Records': ['individual_id','employment_status','occupation_category','sector','monthly_income_pkr','is_overseas_worker'],
    'Health_Records': ['individual_id','health_card','chronic_disease','covid_vaccination','bmi_category','smoking_status'],
    'Census_Enumerators': ['enumerator_code','first_name','last_name','designation','employment_type','performance_rating','households_surveyed'],
    'Audit_Log': ['table_name','record_id','action_type','changed_by','changed_at']
}


def get_important_columns(title, available_columns):
    """Get important columns for a given table/title"""
    for key in IMPORTANT_COLUMNS:
        if key.lower() in title.lower() or title.lower() in key.lower():
            return [c for c in IMPORTANT_COLUMNS[key] if c in available_columns]

    priority = ['name','code','id','type','status','count','population',
                'income','rate','level','category','gender','age']
    scored = []
    for col in available_columns:
        s = sum(1 for kw in priority if kw in col.lower())
        scored.append((s, col))
    scored.sort(key=lambda x: -x[0])
    return [c for _, c in scored[:6]]


# ════════════════════════════════════════════════════════
# PAGES
# ════════════════════════════════════════════════════════

@app.route('/')
def index():
    stats = db.get_summary_stats()
    table_counts = db.get_table_counts()
    return render_template('index.html', stats=stats, table_counts=table_counts)

@app.route('/tables')
def tables():
    return render_template('tables.html')

@app.route('/analytics')
def analytics():
    return render_template('analytics.html')

@app.route('/query')
def query_page():
    return render_template('query.html')

@app.route('/reports')
def reports():
    return render_template('reports.html')


# ════════════════════════════════════════════════════════
# API: DATA WITH SORTING & FILTERING
# ════════════════════════════════════════════════════════

@app.route('/api/table/<table_name>')
def api_table_data(table_name):
    """Get table data with pagination, sorting, and filtering"""
    allowed = ['Provinces','Divisions','Districts','Census_Zones',
               'Households','Individuals','Education_Records',
               'Employment_Records','Health_Records','Census_Enumerators',
               'Audit_Log']

    if table_name not in allowed:
        return jsonify({'error': 'Invalid table name'}), 400

    page       = request.args.get('page', 1, type=int)
    per_page   = request.args.get('per_page', 50, type=int)
    sort_col   = request.args.get('sort', '')
    sort_dir   = request.args.get('dir', 'ASC')
    search     = request.args.get('search', '').strip()
    filter_col = request.args.get('filter_col', '')
    filter_val = request.args.get('filter_val', '').strip()

    offset = (page - 1) * per_page

    # Build WHERE clause
    where_parts = []
    params = []

    if search:
        # Get column names for this table
        col_result, _ = db.execute_query(
            f"SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS "
            f"WHERE TABLE_SCHEMA='PakistanCensus2023' AND TABLE_NAME='{table_name}' "
            f"AND DATA_TYPE IN ('varchar','text','char','enum')")
        if col_result and col_result['rows']:
            search_conditions = []
            for col_row in col_result['rows']:
                col_name = col_row['COLUMN_NAME']
                search_conditions.append(f"`{col_name}` LIKE %s")
                params.append(f"%{search}%")
            if search_conditions:
                where_parts.append('(' + ' OR '.join(search_conditions) + ')')

    if filter_col and filter_val:
        # Validate column exists
        col_check, _ = db.execute_query(
            f"SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS "
            f"WHERE TABLE_SCHEMA='PakistanCensus2023' AND TABLE_NAME='{table_name}' "
            f"AND COLUMN_NAME=%s", (filter_col,))
        if col_check and col_check['rows']:
            where_parts.append(f"`{filter_col}` LIKE %s")
            params.append(f"%{filter_val}%")

    where_clause = ''
    if where_parts:
        where_clause = 'WHERE ' + ' AND '.join(where_parts)

    # Build ORDER BY
    order_clause = ''
    if sort_col:
        sort_direction = 'DESC' if sort_dir.upper() == 'DESC' else 'ASC'
        col_check2, _ = db.execute_query(
            f"SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS "
            f"WHERE TABLE_SCHEMA='PakistanCensus2023' AND TABLE_NAME='{table_name}' "
            f"AND COLUMN_NAME=%s", (sort_col,))
        if col_check2 and col_check2['rows']:
            order_clause = f"ORDER BY `{sort_col}` {sort_direction}"

    # Count query
    count_query = f"SELECT COUNT(*) AS total FROM `{table_name}` {where_clause}"
    count_result, _ = db.execute_query(count_query, tuple(params) if params else None)
    total = count_result['rows'][0]['total'] if count_result else 0

    # Data query
    data_query = f"SELECT * FROM `{table_name}` {where_clause} {order_clause} LIMIT {per_page} OFFSET {offset}"
    result, error = db.execute_query(data_query, tuple(params) if params else None)

    if error:
        return jsonify({'error': error}), 400

    if not result:
        return jsonify({'error': 'No data found'}), 404

    # Get column info for filters
    col_info_query = (
        f"SELECT COLUMN_NAME, DATA_TYPE, COLUMN_TYPE "
        f"FROM INFORMATION_SCHEMA.COLUMNS "
        f"WHERE TABLE_SCHEMA='PakistanCensus2023' AND TABLE_NAME='{table_name}' "
        f"ORDER BY ORDINAL_POSITION"
    )
    col_info_result, _ = db.execute_query(col_info_query)
    column_info = col_info_result['rows'] if col_info_result else []

    # Get ENUM values for filter dropdowns
    enum_values = {}
    for ci in column_info:
        if ci['DATA_TYPE'] == 'enum':
            col_name = ci['COLUMN_NAME']
            enum_query = f"SELECT DISTINCT `{col_name}` AS val FROM `{table_name}` WHERE `{col_name}` IS NOT NULL ORDER BY `{col_name}` LIMIT 50"
            enum_result, _ = db.execute_query(enum_query)
            if enum_result:
                enum_values[col_name] = [r['val'] for r in enum_result['rows']]

    result.update({
        'total': total,
        'page': page,
        'per_page': per_page,
        'total_pages': max(1, (total + per_page - 1) // per_page),
        'column_info': column_info,
        'enum_values': enum_values,
        'sort': sort_col,
        'dir': sort_dir,
        'search': search,
        'filter_col': filter_col,
        'filter_val': filter_val
    })

    return jsonify(result)


@app.route('/api/query', methods=['POST'])
def api_run_query():
    data = request.get_json()
    sql  = data.get('query', '').strip()
    if not sql:
        return jsonify({'error': 'Empty query'}), 400
    blocked = ['DROP','TRUNCATE','ALTER','CREATE','GRANT','REVOKE']
    first = sql.split()[0].upper() if sql.split() else ''
    if first in blocked:
        return jsonify({'error': f'"{first}" not allowed'}), 403
    result, error = db.execute_query(sql)
    if error:
        return jsonify({'error': error}), 400
    return jsonify(result)


# ════════════════════════════════════════════════════════
# STATS ENDPOINTS
# ════════════════════════════════════════════════════════

@app.route('/api/stats/summary')
def api_summary(): return jsonify(db.get_summary_stats())
@app.route('/api/stats/gender')
def api_gender(): return jsonify(db.get_gender_distribution())
@app.route('/api/stats/religion')
def api_religion(): return jsonify(db.get_religion_distribution())
@app.route('/api/stats/ethnic')
def api_ethnic(): return jsonify(db.get_ethnic_distribution())
@app.route('/api/stats/language')
def api_language(): return jsonify(db.get_language_distribution())
@app.route('/api/stats/education')
def api_education(): return jsonify(db.get_education_stats())
@app.route('/api/stats/employment')
def api_employment(): return jsonify(db.get_employment_stats())
@app.route('/api/stats/health')
def api_health(): return jsonify(db.get_health_stats())
@app.route('/api/stats/province')
def api_province(): return jsonify(db.get_province_population())
@app.route('/api/stats/region')
def api_region(): return jsonify(db.get_region_population())
@app.route('/api/stats/age')
def api_age(): return jsonify(db.get_age_distribution())
@app.route('/api/stats/income')
def api_income(): return jsonify(db.get_household_income_distribution())
@app.route('/api/stats/district_type')
def api_district_type(): return jsonify(db.get_district_type_distribution())
@app.route('/api/stats/vaccination')
def api_vaccination(): return jsonify(db.get_vaccination_stats())
@app.route('/api/stats/urban_rural')
def api_urban_rural(): return jsonify(db.get_urban_rural_split())
@app.route('/api/stats/table_counts')
def api_table_counts(): return jsonify(db.get_table_counts())


# ════════════════════════════════════════════════════════
# PDF BUILDER
# ════════════════════════════════════════════════════════

def build_pdf(title, subtitle, columns, rows, mode='full', max_rows=500):
    buffer = BytesIO()
    num_cols = len(columns)

    if num_cols <= 5:
        page_size = A4; usable = A4[0] - 60
    elif num_cols <= 8:
        page_size = landscape(A4); usable = landscape(A4)[0] - 60
    else:
        page_size = landscape(A4); usable = landscape(A4)[0] - 40

    doc = SimpleDocTemplate(buffer, pagesize=page_size,
                            rightMargin=20, leftMargin=20,
                            topMargin=25, bottomMargin=25)
    elements = []
    styles = getSampleStyleSheet()

    t_s = ParagraphStyle('T', parent=styles['Heading1'], fontSize=18,
                         textColor=colors.HexColor('#01411C'),
                         alignment=TA_CENTER, spaceAfter=6,
                         fontName='Helvetica-Bold')
    s_s = ParagraphStyle('S', parent=styles['Normal'], fontSize=11,
                         textColor=colors.HexColor('#006633'),
                         alignment=TA_CENTER, spaceAfter=4)
    m_s = ParagraphStyle('M', parent=styles['Normal'], fontSize=8,
                         textColor=colors.grey, alignment=TA_CENTER, spaceAfter=12)
    badge_s = ParagraphStyle('B', parent=styles['Normal'], fontSize=10,
                             textColor=colors.white, alignment=TA_CENTER, spaceAfter=10)
    foot_s = ParagraphStyle('F', parent=styles['Normal'], fontSize=7,
                            textColor=colors.grey, alignment=TA_CENTER)
    cell_s = ParagraphStyle('Cell', fontSize=7, leading=9, fontName='Helvetica')
    hdr_s = ParagraphStyle('HC', fontSize=7, leading=9,
                           fontName='Helvetica-Bold', textColor=colors.white)

    elements.append(Paragraph("ISLAMIC REPUBLIC OF PAKISTAN", t_s))
    elements.append(Paragraph(f"<b>{title}</b>", s_s))

    badge_txt = (f"⭐ SUMMARY REPORT — {num_cols} Key Columns"
                 if mode == 'summary'
                 else f"📄 FULL DATA — {num_cols} Columns")
    badge_bg = colors.HexColor('#006633') if mode == 'summary' else colors.HexColor('#01411C')
    bt = Table([[Paragraph(badge_txt, badge_s)]], colWidths=[usable])
    bt.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,-1), badge_bg),
        ('TOPPADDING',(0,0),(-1,-1),6),
        ('BOTTOMPADDING',(0,0),(-1,-1),6),
    ]))
    elements.append(bt)
    elements.append(Spacer(1,6))

    if subtitle:
        elements.append(Paragraph(f"<i>{subtitle}</i>", m_s))
    elements.append(Paragraph(
        f"Generated: {datetime.now().strftime('%B %d, %Y %H:%M')} | "
        f"Records: {len(rows):,} | pbs.gov.pk", m_s))
    elements.append(Spacer(1,8))

    header_labels = [c.replace('_',' ').title() for c in columns]
    col_max = []
    for i, c in enumerate(columns):
        mx = len(header_labels[i])
        for r in rows[:100]:
            mx = max(mx, len(str(r.get(c,'') or '')))
        col_max.append(min(mx, 40))

    tc = sum(col_max) or 1
    cw = [(c/tc)*usable for c in col_max]
    cw = [max(w, 40) for w in cw]
    tw = sum(cw)
    if tw > usable:
        sc = usable / tw
        cw = [w*sc for w in cw]

    td = [[Paragraph(h, hdr_s) for h in header_labels]]
    rts = min(len(rows), max_rows)
    for row in rows[:rts]:
        rd = []
        for c in columns:
            v = row.get(c, '')
            if v is None: v = '-'
            elif isinstance(v, float): v = f"{v:,.2f}"
            elif isinstance(v, int): v = f"{v:,}"
            vs = str(v)
            if len(vs) > 80: vs = vs[:77] + '...'
            rd.append(Paragraph(vs, cell_s))
        td.append(rd)

    tbl = Table(td, colWidths=cw, repeatRows=1)
    tbl.setStyle(TableStyle([
        ('BACKGROUND',(0,0),(-1,0), colors.HexColor('#01411C')),
        ('TEXTCOLOR',(0,0),(-1,0), colors.white),
        ('ALIGN',(0,0),(-1,0),'CENTER'),
        ('VALIGN',(0,0),(-1,-1),'MIDDLE'),
        ('BOTTOMPADDING',(0,0),(-1,0),6),
        ('TOPPADDING',(0,0),(-1,0),6),
        ('BOTTOMPADDING',(0,1),(-1,-1),4),
        ('TOPPADDING',(0,1),(-1,-1),4),
        ('LEFTPADDING',(0,0),(-1,-1),4),
        ('RIGHTPADDING',(0,0),(-1,-1),4),
        ('GRID',(0,0),(-1,-1),0.4, colors.HexColor('#cccccc')),
        ('LINEBELOW',(0,0),(-1,0),1.5, colors.HexColor('#01411C')),
        ('ROWBACKGROUNDS',(0,1),(-1,-1),
         [colors.white, colors.HexColor('#f0f7f0')]),
    ]))
    elements.append(tbl)

    if len(rows) > max_rows:
        elements.append(Spacer(1,10))
        elements.append(Paragraph(
            f"<i>Showing {max_rows} of {len(rows):,}. Use CSV for full data.</i>", m_s))

    elements.append(Spacer(1,20))
    elements.append(Paragraph(
        "Pakistan Bureau of Statistics | Digital Census 2023 | Generated by Saqib Rehman | Advance DBMS Project", foot_s))

    doc.build(elements)
    buffer.seek(0)
    return buffer


# ════════════════════════════════════════════════════════
# PDF & CSV EXPORT ENDPOINTS
# ════════════════════════════════════════════════════════

@app.route('/api/export/pdf/full', methods=['POST'])
@app.route('/api/export/pdf', methods=['POST'])
def export_pdf_full():
    try:
        d = request.get_json()
        title = d.get('title','Report')
        subtitle = d.get('subtitle','')
        columns = d.get('columns',[])
        rows = d.get('rows',[])
        if not columns or not rows:
            return jsonify({'error':'No data'}), 400
        buf = build_pdf(title, subtitle, columns, rows, 'full', 500)
        fn = f"PBS_FULL_{title.replace(' ','_')}_{datetime.now():%Y%m%d_%H%M%S}.pdf"
        return send_file(buf, mimetype='application/pdf', as_attachment=True, download_name=fn)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/export/pdf/summary', methods=['POST'])
def export_pdf_summary():
    try:
        d = request.get_json()
        title = d.get('title','Report')
        subtitle = d.get('subtitle','Summary')
        columns = d.get('columns',[])
        rows = d.get('rows',[])
        if not columns or not rows:
            return jsonify({'error':'No data'}), 400
        imp = get_important_columns(title, columns)
        if not imp: imp = columns[:6]
        filtered = [{c: row.get(c) for c in imp} for row in rows]
        buf = build_pdf(title, subtitle, imp, filtered, 'summary', 300)
        fn = f"PBS_SUMMARY_{title.replace(' ','_')}_{datetime.now():%Y%m%d_%H%M%S}.pdf"
        return send_file(buf, mimetype='application/pdf', as_attachment=True, download_name=fn)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/export/csv', methods=['POST'])
def export_csv():
    try:
        import csv; from io import StringIO
        d = request.get_json()
        cols = d.get('columns',[]); rows = d.get('rows',[]); t = d.get('title','export')
        if not cols or not rows: return jsonify({'error':'No data'}), 400
        si = StringIO()
        w = csv.DictWriter(si, fieldnames=cols); w.writeheader()
        for r in rows: w.writerow({c: str(r.get(c,'')) for c in cols})
        buf = BytesIO(si.getvalue().encode('utf-8-sig'))
        fn = f"PBS_{t.replace(' ','_')}_{datetime.now():%Y%m%d_%H%M%S}.csv"
        return send_file(buf, mimetype='text/csv', as_attachment=True, download_name=fn)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/export/csv/summary', methods=['POST'])
def export_csv_summary():
    try:
        import csv; from io import StringIO
        d = request.get_json()
        cols = d.get('columns',[]); rows = d.get('rows',[]); t = d.get('title','export')
        if not cols or not rows: return jsonify({'error':'No data'}), 400
        imp = get_important_columns(t, cols)
        if not imp: imp = cols[:6]
        si = StringIO()
        w = csv.DictWriter(si, fieldnames=imp); w.writeheader()
        for r in rows: w.writerow({c: str(r.get(c,'')) for c in imp})
        buf = BytesIO(si.getvalue().encode('utf-8-sig'))
        fn = f"PBS_SUMMARY_{t.replace(' ','_')}_{datetime.now():%Y%m%d_%H%M%S}.csv"
        return send_file(buf, mimetype='text/csv', as_attachment=True, download_name=fn)
    except Exception as e:
        return jsonify({'error': str(e)}), 500


if __name__ == '__main__':
    app.run(debug=True, port=5000)