import mysql.connector
from mysql.connector import Error


class Database:
    """Pakistan Census 2023 Database Handler (PBS Data)"""

    def __init__(self):
        self.config = {
            'host':            'localhost',
            'user':            'root',
            'password':        '123456789',                      # ← YOUR MySQL PASSWORD
            'database':        'PakistanCensus2023',    # ← NEW DATABASE
            'autocommit':      True,
            'connect_timeout': 30
        }

    def get_connection(self):
        try:
            conn = mysql.connector.connect(**self.config)
            if conn.is_connected():
                return conn
        except Error as e:
            print(f"DB Connection Error: {e}")
            return None

    def execute_query(self, query, params=None):
        conn = cursor = None
        try:
            conn = self.get_connection()
            if conn is None:
                return {'error': 'Database connection failed'}, None
            cursor = conn.cursor(dictionary=True)
            cursor.execute(query, params)
            if cursor.description:
                columns = [d[0] for d in cursor.description]
                rows = cursor.fetchall()
                for row in rows:
                    for k, v in row.items():
                        if isinstance(v, bytes):
                            row[k] = v.decode('utf-8')
                        elif hasattr(v, 'isoformat'):
                            row[k] = v.isoformat()
                        elif isinstance(v, set):
                            row[k] = list(v)
                return {'columns': columns, 'rows': rows, 'count': len(rows)}, None
            else:
                return {'message': f'Rows affected: {cursor.rowcount}',
                        'rows_affected': cursor.rowcount}, None
        except Error as e:
            return None, str(e)
        finally:
            if cursor: cursor.close()
            if conn and conn.is_connected(): conn.close()

    # ── STATS ────────────────────────────────────────────

    def get_table_counts(self):
        q = """
            SELECT 'Provinces'           AS name, COUNT(*) AS count FROM Provinces
            UNION ALL SELECT 'Divisions',          COUNT(*) FROM Divisions
            UNION ALL SELECT 'Districts',          COUNT(*) FROM Districts
            UNION ALL SELECT 'Census_Zones',       COUNT(*) FROM Census_Zones
            UNION ALL SELECT 'Households',         COUNT(*) FROM Households
            UNION ALL SELECT 'Individuals',        COUNT(*) FROM Individuals
            UNION ALL SELECT 'Education_Records',  COUNT(*) FROM Education_Records
            UNION ALL SELECT 'Employment_Records', COUNT(*) FROM Employment_Records
            UNION ALL SELECT 'Health_Records',     COUNT(*) FROM Health_Records
            UNION ALL SELECT 'Census_Enumerators', COUNT(*) FROM Census_Enumerators
        """
        r, _ = self.execute_query(q)
        return r['rows'] if r else []

    def get_gender_distribution(self):
        r, _ = self.execute_query(
            "SELECT gender, COUNT(*) AS count FROM Individuals GROUP BY gender ORDER BY count DESC")
        return r['rows'] if r else []

    def get_religion_distribution(self):
        r, _ = self.execute_query(
            "SELECT religion, COUNT(*) AS count FROM Individuals GROUP BY religion ORDER BY count DESC")
        return r['rows'] if r else []

    def get_ethnic_distribution(self):
        r, _ = self.execute_query(
            "SELECT ethnic_group, COUNT(*) AS count FROM Individuals GROUP BY ethnic_group ORDER BY count DESC")
        return r['rows'] if r else []

    def get_language_distribution(self):
        r, _ = self.execute_query(
            "SELECT mother_tongue, COUNT(*) AS count FROM Individuals GROUP BY mother_tongue ORDER BY count DESC LIMIT 10")
        return r['rows'] if r else []

    def get_education_stats(self):
        r, _ = self.execute_query(
            "SELECT education_level, COUNT(*) AS count FROM Education_Records GROUP BY education_level ORDER BY count DESC")
        return r['rows'] if r else []

    def get_employment_stats(self):
        r, _ = self.execute_query("""
            SELECT employment_status, COUNT(*) AS count,
                   ROUND(AVG(monthly_income_pkr),2) AS avg_income
            FROM Employment_Records
            GROUP BY employment_status ORDER BY count DESC
        """)
        return r['rows'] if r else []

    def get_health_stats(self):
        r, _ = self.execute_query("""
            SELECT chronic_disease, COUNT(*) AS count
            FROM Health_Records WHERE chronic_disease != 'None'
            GROUP BY chronic_disease ORDER BY count DESC
        """)
        return r['rows'] if r else []

    def get_province_population(self):
        """Real Pakistan Province Population (PBS 2023)"""
        r, _ = self.execute_query("""
            SELECT province_name, region,
                   population_2023 AS population,
                   urban_population, rural_population,
                   literacy_rate, growth_rate
            FROM Provinces
            ORDER BY population_2023 DESC
        """)
        return r['rows'] if r else []

    def get_region_population(self):
        r, _ = self.execute_query("""
            SELECT region, SUM(population_2023) AS population
            FROM Provinces GROUP BY region ORDER BY population DESC
        """)
        return r['rows'] if r else []

    def get_age_distribution(self):
        r, _ = self.execute_query("""
            SELECT
                CASE
                    WHEN age BETWEEN 0  AND 14  THEN '0-14 Child'
                    WHEN age BETWEEN 15 AND 24  THEN '15-24 Youth'
                    WHEN age BETWEEN 25 AND 44  THEN '25-44 Adult'
                    WHEN age BETWEEN 45 AND 59  THEN '45-59 Middle'
                    WHEN age BETWEEN 60 AND 74  THEN '60-74 Senior'
                    WHEN age >= 75              THEN '75+ Elderly'
                    ELSE 'Unknown'
                END AS age_group,
                COUNT(*) AS count
            FROM Individuals
            GROUP BY age_group ORDER BY age_group
        """)
        return r['rows'] if r else []

    def get_household_income_distribution(self):
        r, _ = self.execute_query("""
            SELECT
                CASE
                    WHEN monthly_income_pkr < 30000   THEN 'Below 30K (Poverty)'
                    WHEN monthly_income_pkr < 80000   THEN '30K-80K (Lower Middle)'
                    WHEN monthly_income_pkr < 200000  THEN '80K-200K (Middle)'
                    WHEN monthly_income_pkr < 500000  THEN '200K-500K (Upper Middle)'
                    ELSE 'Above 500K (Rich)'
                END AS income_bracket,
                COUNT(*) AS count
            FROM Households GROUP BY income_bracket ORDER BY count DESC
        """)
        return r['rows'] if r else []

    def get_district_type_distribution(self):
        r, _ = self.execute_query(
            "SELECT district_type, COUNT(*) AS count FROM Districts GROUP BY district_type ORDER BY count DESC")
        return r['rows'] if r else []

    def get_vaccination_stats(self):
        r, _ = self.execute_query(
            "SELECT covid_vaccination, COUNT(*) AS count FROM Health_Records GROUP BY covid_vaccination ORDER BY count DESC")
        return r['rows'] if r else []

    def get_urban_rural_split(self):
        r, _ = self.execute_query("""
            SELECT 'Urban' AS area_type, SUM(urban_population) AS population FROM Provinces
            UNION ALL
            SELECT 'Rural', SUM(rural_population) FROM Provinces
        """)
        return r['rows'] if r else []

    def get_table_data(self, table_name, page=1, per_page=50):
        allowed = ['Provinces', 'Divisions', 'Districts', 'Census_Zones',
                   'Households', 'Individuals', 'Education_Records',
                   'Employment_Records', 'Health_Records', 'Census_Enumerators',
                   'Audit_Log']
        if table_name not in allowed:
            return None, 'Invalid table'
        offset = (page - 1) * per_page
        result, _      = self.execute_query(f"SELECT * FROM {table_name} LIMIT {per_page} OFFSET {offset}")
        count_result, _ = self.execute_query(f"SELECT COUNT(*) AS total FROM {table_name}")
        if not result:
            return None, 'Failed'
        total = count_result['rows'][0]['total'] if count_result else 0
        result.update({
            'total': total,
            'page': page,
            'per_page': per_page,
            'total_pages': (total + per_page - 1) // per_page
        })
        return result, None

    def get_summary_stats(self):
        """Real PBS Census 2023 Statistics"""
        stats = {}
        queries = {
            'real_population':   "SELECT SUM(population_2023) AS val FROM Provinces",
            'real_male':         "SELECT SUM(male_population) AS val FROM Provinces",
            'real_female':       "SELECT SUM(female_population) AS val FROM Provinces",
            'real_urban':        "SELECT SUM(urban_population) AS val FROM Provinces",
            'real_rural':        "SELECT SUM(rural_population) AS val FROM Provinces",
            'real_households':   "SELECT SUM(total_households) AS val FROM Provinces",
            'total_provinces':   "SELECT COUNT(*) AS val FROM Provinces",
            'total_divisions':   "SELECT COUNT(*) AS val FROM Divisions",
            'total_districts':   "SELECT COUNT(*) AS val FROM Districts",
            'sample_population': "SELECT COUNT(*) AS val FROM Individuals",
            'sample_households': "SELECT COUNT(*) AS val FROM Households",
            'avg_age':           "SELECT ROUND(AVG(age),1) AS val FROM Individuals",
            'avg_income':        "SELECT ROUND(AVG(monthly_income_pkr),0) AS val FROM Households",
            'literacy_rate':     "SELECT ROUND(AVG(literacy_rate),1) AS val FROM Provinces",
            'sample_literacy':   """SELECT ROUND(SUM(CASE WHEN literacy_status='Literate'
                                    THEN 1 ELSE 0 END)*100.0/COUNT(*),1) AS val
                                    FROM Education_Records""",
            'employment_rate':   """SELECT ROUND(SUM(CASE WHEN employment_status
                                    IN ('Employed','Self-Employed','Overseas Worker')
                                    THEN 1 ELSE 0 END)*100.0/COUNT(*),1) AS val
                                    FROM Employment_Records""",
            'insurance_coverage':"""SELECT ROUND(SUM(CASE WHEN health_card != 'None'
                                    THEN 1 ELSE 0 END)*100.0/COUNT(*),1) AS val
                                    FROM Health_Records"""
        }
        for key, q in queries.items():
            r, err = self.execute_query(q)
            if not err and r and r['rows']:
                val = r['rows'][0]['val']
                stats[key] = float(val) if val is not None else 0
            else:
                stats[key] = 0
        return stats