import csv
import io
import os
import secrets
import string
from flask import Flask, Response, flash, redirect, render_template, request, url_for
from flask_login import (
    LoginManager,
    UserMixin,
    current_user,
    login_required,
    login_user,
    logout_user,
)
from flask_sqlalchemy import SQLAlchemy
from werkzeug.security import check_password_hash, generate_password_hash

app = Flask(__name__)
app.config['SECRET_KEY'] = os.environ.get('secret_key', 'change-me-secret-key')

db_user = os.environ.get('db_user', 'r-d-bobrov')
db_pass = os.environ.get('db_pass', 'B%21v5B9o%40eX2pZ%23wN')
db_host = os.environ.get('db_host', '80.250.189.52')
db_port = os.environ.get('db_port', '5432')
db_name = os.environ.get('db_name', 'db_r_d_bobrov')

app.config['SQLALCHEMY_DATABASE_URI'] = (
    f'postgresql+psycopg2://{db_user}:{db_pass}@{db_host}:{db_port}/{db_name}'
)
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False

db = SQLAlchemy(app)
login_manager = LoginManager()
login_manager.init_app(app)
login_manager.login_view = 'login'

panel_roles = ('admin', 'director', 'staff')
reader_manage_roles = ('admin', 'staff')
report_export_roles = ('admin', 'director')

class User(UserMixin, db.Model):
    __tablename__ = 'users_auth'
    __table_args__ = {'schema': 'public'}

    id = db.Column(db.Integer, primary_key=True)
    username = db.Column(db.String(100), unique=True, nullable=False)
    password_hash = db.Column(db.String(200), nullable=False)
    role = db.Column(db.String(20), nullable=False)  # admin, director, staff, reader
    linked_id = db.Column(db.Integer)

@login_manager.user_loader
def load_user(user_id):
    return db.session.get(User, int(user_id))

def generate_password(length=10):
    alphabet = string.ascii_letters + string.digits
    return ''.join(secrets.choice(alphabet) for _ in range(length))

@app.route('/')
def index():
    return redirect(url_for('login'))

@app.route('/login', methods=['GET', 'POST'])
def login():
    if request.method == 'POST':
        username = request.form.get('username', '').strip()
        password = request.form.get('password', '').strip()

        user = User.query.filter_by(username=username).first()

        if user and check_password_hash(user.password_hash, password):
            login_user(user)
            if user.role in panel_roles:
                return redirect(url_for('admin_dashboard'))
            return redirect(url_for('user_dashboard'))
        flash('неверный логин или пароль')
    return render_template('login.html')

@app.route('/logout')
@login_required
def logout():
    logout_user()
    return redirect(url_for('login'))

@app.route('/dashboard')
@login_required
def user_dashboard():
    if current_user.role != 'reader':
        return 'доступ запрещен', 403

    books_on_hand = []
    if current_user.linked_id:
        loans_query = """
            select p.title, bl.loan_date, bl.due_date
            from public.book_loans bl
            join public.publication_copies pc on bl.copy_number = pc.copy_number
            join public.publications p on pc.publication_id = p.publication_id
            where bl.reader_card_number = :uid
              and bl.return_date is null
            order by bl.due_date
        """
        books_on_hand = db.session.execute(
            db.text(loans_query), {'uid': current_user.linked_id}
        ).fetchall()

    available_query = """
        select
            p.title,
            a.last_name || ' ' || a.first_name as author_name,
            count(pc.copy_number) as free_count
        from public.publications p
        join public.authors a on p.author_id = a.author_id
        join public.publication_copies pc on p.publication_id = pc.publication_id
        where pc.copy_number not in (
            select bl.copy_number
            from public.book_loans bl
            where bl.return_date is null
        )
        group by p.publication_id, p.title, a.last_name, a.first_name
        order by p.title
    """
    available_books = db.session.execute(db.text(available_query)).fetchall()

    return render_template(
        'user_dashboard.html',
        books=books_on_hand,
        available_books=available_books,
    )

@app.route('/admin')
@login_required
def admin_dashboard():
    if current_user.role not in panel_roles:
        return 'доступ запрещен', 403

    active_loans = db.session.execute(db.text(
        'select count(*) from public.book_loans where return_date is null'
    )).scalar()

    top_books_query = """
        select p.title, count(bl.loan_id) as count_loans
        from public.book_loans bl
        join public.publication_copies pc on bl.copy_number = pc.copy_number
        join public.publications p on pc.publication_id = p.publication_id
        group by p.title
        order by count_loans desc
        limit 5
    """
    top_books = db.session.execute(db.text(top_books_query)).fetchall()

    categories_query = """
        select rc.category_name, count(r.reader_card_number) as count_readers
        from public.readers r
        join public.reader_categories rc on r.category_id = rc.category_id
        group by rc.category_name
    """
    categories_stats = db.session.execute(db.text(categories_query)).fetchall()

    loans_by_reader_query = """
        select
            r.reader_card_number,
            r.last_name || ' ' || r.first_name as reader_name,
            count(bl.loan_id) as books_count
        from public.readers r
        left join public.book_loans bl
            on r.reader_card_number = bl.reader_card_number
           and bl.return_date is null
        group by r.reader_card_number, r.last_name, r.first_name
        order by books_count desc, r.reader_card_number
    """
    loans_by_reader = db.session.execute(db.text(loans_by_reader_query)).fetchall()

    readers_list = []
    if current_user.role in reader_manage_roles:
        readers_list = db.session.execute(db.text("""
            select reader_card_number, last_name || ' ' || first_name as full_name
            from public.readers
            order by reader_card_number
        """)).fetchall()

    auth_users = []
    if current_user.role == 'admin':
        auth_users = User.query.order_by(User.id).all()

    return render_template(
        'admin_dashboard.html',
        active_loans=active_loans,
        top_books=top_books,
        categories_stats=categories_stats,
        loans_by_reader=loans_by_reader,
        readers_list=readers_list,
        auth_users=auth_users,
    )

@app.route('/admin/report/loans_csv')
@login_required
def export_loans_csv():
    if current_user.role not in report_export_roles:
        return 'доступ запрещен', 403

    query = """
        select
            r.reader_card_number,
            r.last_name || ' ' || r.first_name as reader_name,
            count(bl.loan_id) as books_count,
            coalesce(string_agg(p.title, '; ' order by p.title), '-') as titles
        from public.readers r
        left join public.book_loans bl
            on r.reader_card_number = bl.reader_card_number
           and bl.return_date is null
        left join public.publication_copies pc
            on bl.copy_number = pc.copy_number
        left join public.publications p
            on pc.publication_id = p.publication_id
        group by r.reader_card_number, r.last_name, r.first_name
        order by books_count desc, r.reader_card_number
    """
    rows = db.session.execute(db.text(query)).fetchall()

    output = io.StringIO()
    writer = csv.writer(output, delimiter=';')
    writer.writerow(['номер билета', 'читатель', 'книг на руках', 'названия'])
    for row in rows:
        writer.writerow([row[0], row[1], row[2], row[3]])

    csv_data = '\ufeff' + output.getvalue()
    return Response(
        csv_data,
        mimetype='text/csv; charset=utf-8',
        headers={'content-disposition': 'attachment; filename=loans_report.csv'},
    )

@app.route('/admin/set_reader_password', methods=['POST'])
@login_required
def set_reader_password():
    if current_user.role not in reader_manage_roles:
        return 'доступ запрещен', 403

    reader_id_raw = request.form.get('reader_id', '').strip()
    custom_password = request.form.get('new_password', '').strip()

    if not reader_id_raw.isdigit():
        flash('выберите читателя')
        return redirect(url_for('admin_dashboard'))

    reader_id = int(reader_id_raw)
    plain_password = custom_password if custom_password else generate_password(10)
    hashed = generate_password_hash(plain_password)

    account = User.query.filter_by(role='reader', linked_id=reader_id).first()
    if account:
        account.password_hash = hashed
        login_name = account.username
    else:
        login_name = f'reader{reader_id}'
        suffix = 1
        while User.query.filter_by(username=login_name).first():
            login_name = f'reader{reader_id}_{suffix}'
            suffix += 1
        account = User(
            username=login_name,
            password_hash=hashed,
            role='reader',
            linked_id=reader_id,
        )
        db.session.add(account)

    db.session.commit()
    flash(f'пароль обновлен. логин: {login_name}, пароль: {plain_password}', 'success')
    return redirect(url_for('admin_dashboard'))

@app.route('/admin/add_reader', methods=['POST'])
@login_required
def add_reader():
    if current_user.role not in reader_manage_roles:
        return 'доступ запрещен', 403

    last_name = request.form.get('surname', '').strip()
    first_name = request.form.get('name', '').strip()
    middle_name = request.form.get('patronymic', '').strip() or None
    birth_date = request.form.get('birth_date', '').strip()
    city = request.form.get('city', '').strip()
    street = request.form.get('street', '').strip()
    building_number = request.form.get('house', '').strip()
    phone = request.form.get('phone', '').strip() or None
    category_id = request.form.get('category_id', '').strip()
    additional_info = request.form.get('additional', '').strip() or None

    required = {
        'фамилия': last_name,
        'имя': first_name,
        'дата рождения': birth_date,
        'город': city,
        'улица': street,
        'дом': building_number,
        'категория': category_id,
    }
    missing = [k for k, v in required.items() if not v]
    if missing:
        flash(f"заполните обязательные поля: {', '.join(missing)}")
        return redirect(url_for('admin_dashboard'))

    try:
        addr_query = """
            insert into public.addresses (city, street, building_number)
            values (:city, :street, :building_number)
            returning address_id
        """
        new_addr_id = db.session.execute(db.text(addr_query), {
            'city': city,
            'street': street,
            'building_number': building_number,
        }).scalar()

        reader_query = """
            insert into public.readers
                (last_name, first_name, middle_name, birth_date, address_id,
                 phone, category_id, additional_info)
            values
                (:last_name, :first_name, :middle_name, :birth_date, :address_id,
                 :phone, :category_id, :additional_info)
            returning reader_card_number
        """
        reader_id = db.session.execute(db.text(reader_query), {
            'last_name': last_name,
            'first_name': first_name,
            'middle_name': middle_name,
            'birth_date': birth_date,
            'address_id': new_addr_id,
            'phone': phone,
            'category_id': int(category_id),
            'additional_info': additional_info,
        }).scalar()

        login_name = f'reader{reader_id}'
        suffix = 1
        while User.query.filter_by(username=login_name).first():
            login_name = f'reader{reader_id}_{suffix}'
            suffix += 1

        plain_password = generate_password(10)
        new_user = User(
            username=login_name,
            password_hash=generate_password_hash(plain_password),
            role='reader',
            linked_id=reader_id,
        )
        db.session.add(new_user)
        db.session.commit()

        flash(
            f'читатель {last_name} {first_name} добавлен. '
            f'логин: {login_name}, пароль: {plain_password}.',
            'success',
        )
    except Exception as e:
        db.session.rollback()
        flash(f'ошибка при добавлении: {e}')

    return redirect(url_for('admin_dashboard'))

@app.cli.command('init-db')
def init_db():
    db.create_all()

    for uname, pwd, role, linked in [
        ('admin', 'admin123', 'admin', None),
        ('director', 'director123', 'director', None),
        ('staff', 'staff123', 'staff', 1),
        ('reader', 'reader123', 'reader', 1),
    ]:
        u = User.query.filter_by(username=uname).first()
        if u:
            u.password_hash = generate_password_hash(pwd)
            u.role = role
            u.linked_id = linked
        else:
            db.session.add(User(
                username=uname,
                password_hash=generate_password_hash(pwd),
                role=role,
                linked_id=linked,
            ))

    db.session.commit()
    print('учетные записи admin, director, staff, reader созданы/обновлены')

if __name__ == '__main__':
    app.run(debug=True)
