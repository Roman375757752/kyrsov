from app import app, db, User
from werkzeug.security import generate_password_hash

with app.app_context():
    db.create_all()

    User.query.filter(
        User.username.in_(['admin', 'director', 'staff', 'reader', 'user'])
    ).delete(synchronize_session=False)
    db.session.commit()

    users = [
        ('admin', 'admin123', 'admin', None),
        ('director', 'director123', 'director', None),
        ('staff', 'staff123', 'staff', 1),
        ('reader', 'reader123', 'reader', 1),
    ]

    for uname, pwd, role, linked in users:
        db.session.add(User(
            username=uname,
            password_hash=generate_password_hash(pwd),
            role=role,
            linked_id=linked,
        ))

    db.session.commit()
    print('учетные записи admin, director, staff, reader созданы')
