# 🏠 HostelHub — Student Hostel Application Management System

**Complete hostel accommodation management platform with real-time notifications, room browsing, and admin dashboard.**

---

## ✨ What's New

✅ **Scroll Up/Down Navigation** - Floating buttons appear when you scroll down (works on all pages)  
✅ **Real MySQL Database** - Complete schema with sample data for immediate testing  
✅ **Secure Authentication** - Session-based login for students and admins  
✅ **Room Management** - Browse, filter, and apply for available rooms  
✅ **Admin Dashboard** - Manage applications, hostels, rooms, and send notifications  
✅ **Real-time Notifications** - Students receive instant updates on their applications  

---

## 🚀 Quick Start (60 seconds)

### Option A: One-Click Start (Recommended)
```bash
# Double-click this file:
c:\Apache\apache-tomcat-10.1.50\webapps\Hstler\START.bat
```
This will:
- ✓ Start MySQL Server
- ✓ Start Apache Tomcat
- ✓ Open HostelHub in your browser

### Option B: Manual Start

**Step 1: Start MySQL**
```cmd
net start MySQL80
```

**Step 2: Create Database**
```cmd
mysql -u root -p < c:\Apache\apache-tomcat-10.1.50\webapps\Hstler\database\setup-complete.sql
```

**Step 3: Start Tomcat**
```cmd
cd c:\Apache\apache-tomcat-10.1.50\bin
startup.bat
```

**Step 4: Open in Browser**
```
http://localhost:8080/Hstler/
```

---

## 🔐 Demo Credentials

### 👤 Student Account
- **Email:** `john@student.com`
- **Password:** `student123`
- **Features:** Browse rooms, apply, track applications, get notifications

### Alternative Student
- **Email:** `jane@student.com`
- **Password:** `student123`

### 🔑 Admin Account
- **Email:** `admin@hostel.com`
- **Password:** `admin` (demo hash)
- **Features:** Manage applications, rooms, students, send notifications

---

## 📊 Database Structure

### Tables Created
```
✓ users              - Student accounts (2 sample users)
✓ admins             - Admin accounts (1 admin)
✓ hostels            - Hostel buildings (4 hostels)
✓ rooms              - Individual rooms (12 rooms)
✓ applications       - Room applications
✓ room_assignments   - Confirmed assignments
✓ notifications      - Messages & alerts
```

### Sample Data Included
- **4 Hostels:** Male, Female, Mixed (on-campus and off-campus)
- **12 Rooms:** Single, double, triple, and quad rooms
- **2 Students:** With pre-populated profiles
- **3 Notifications:** Welcome and status updates

---

## 🔗 Application URLs

| Page | URL | Access |
|------|-----|--------|
| Home | `http://localhost:8080/Hstler/` | Public |
| Student Login | `http://localhost:8080/Hstler/login.jsp` | Public |
| Register | `http://localhost:8080/Hstler/register.jsp` | Public |
| Browse Rooms | `http://localhost:8080/Hstler/rooms` | Student Login |
| My Dashboard | `http://localhost:8080/Hstler/dashboard.jsp` | Student Login |
| Apply for Room | `http://localhost:8080/Hstler/application` | Student Login |
| My Profile | `http://localhost:8080/Hstler/profile` | Student Login |
| Notifications | `http://localhost:8080/Hstler/notifications` | Student Login |
| Admin Login | `http://localhost:8080/Hstler/admin-login.jsp` | Public |
| Admin Dashboard | `http://localhost:8080/Hstler/admin/dashboard` | Admin Login |
| Setup Guide | `http://localhost:8080/Hstler/SETUP_GUIDE.html` | Public |
| DB Test | `http://localhost:8080/Hstler/test-db.jsp` | Public |

---

## ✅ Feature Checklist

### Student Features
- [x] User Registration & Profile Management
- [x] Secure Login/Logout
- [x] Browse Available Rooms with Filters
  - Filter by: Hostel, Room Type, Max Price, Availability
- [x] Apply for Rooms
- [x] Track Application Status
  - Pending, Approved, Rejected, etc.
- [x] View Assigned Room Details
- [x] Real-time Notifications
  - Application updates
  - New room availability
  - Messages from admin
- [x] My Room Details
  - Current room assignment
  - Room details and amenities
  - Hostel contact info
- [x] Scroll Navigation (New!)
  - Floating up/down buttons when scrolled

### Admin Features
- [x] Admin Dashboard with Statistics
  - Total students, hostels, available rooms, applications
- [x] Manage Applications
  - Review, approve, reject
- [x] Manage Hostels & Rooms
  - Add, edit, manage capacity and status
- [x] Manage Students
  - View all students
  - Edit student information
- [x] Send Notifications
  - Broadcast to all students
  - Send to individual students
- [x] View Statistics & Reports

---

## 🛠️ Technical Stack

- **Backend:** Java (Servlets)
- **Frontend:** HTML5, CSS3, JavaScript
- **Database:** MySQL 8.0+
- **Server:** Apache Tomcat 10.1.50
- **Authentication:** Session-based
- **Password Hashing:** SHA-256 (production: bcrypt recommended)

---

## 📁 File Structure

```
Hstler/
├── index.jsp                    # Home page
├── login.jsp                    # Student login
├── admin-login.jsp              # Admin login
├── register.jsp                 # Student registration
├── dashboard.jsp                # Student dashboard
├── rooms.jsp                    # Browse rooms
├── apply.jsp                    # Apply for room
├── my-room.jsp                  # View assigned room
├── profile.jsp                  # User profile
├── notifications.jsp            # Notifications
├── test-db.jsp                  # Database connection test
├── SETUP_GUIDE.html             # Setup instructions
├── START.bat                    # Quick start script
├── css/
│   └── style.css               # Main stylesheet
├── js/
│   └── main.js                 # JavaScript (with scroll nav)
├── database/
│   ├── schema.sql              # Database schema
│   ├── setup-complete.sql      # Complete setup with data
│   └── setup-db.bat            # Database setup script
├── WEB-INF/
│   ├── web.xml                 # Servlet configuration
│   ├── includes/
│   │   ├── sidebar.jsp         # Navigation sidebar
│   │   └── admin-sidebar.jsp   # Admin sidebar
│   ├── lib/                    # JAR dependencies
│   ├── classes/                # Compiled servlets
│   └── src/                    # Java source
└── admin/                      # Admin pages
```

---

## 🔧 Troubleshooting

### MySQL won't start
```cmd
# Check if it's already running
tasklist | find "mysqld"

# Start MySQL
net start MySQL80

# If service name is different:
net start MySQL80   (or MySQL57, MySQL84, etc.)
```

### Database connection error
```
1. Verify MySQL is running: net start MySQL80
2. Check database: mysql -u root -p -e "SHOW DATABASES;"
3. Run setup: mysql -u root -p < database/setup-complete.sql
4. Test connection: http://localhost:8080/Hstler/test-db.jsp
```

### 404 or page not found
```
1. Verify Tomcat is running: http://localhost:8080
2. Check logs: c:\Apache\apache-tomcat-10.1.50\logs\
3. Restart Tomcat
4. Check JSP file exists
```

### Scroll navigation buttons not showing
```
1. Scroll down at least 200px on the page
2. Buttons should appear in bottom-right corner
3. Press F12 to check browser console for errors
4. Clear browser cache if needed
```

### Lost database
```
# Quickly recreate everything:
mysql -u root -p < c:\Apache\apache-tomcat-10.1.50\webapps\Hstler\database\setup-complete.sql
```

---

## 📖 Testing Workflow

### As a Student:
1. Go to: `http://localhost:8080/Hstler/register.jsp`
2. Create a new account (or use demo: `john@student.com / student123`)
3. Login to dashboard
4. Go to "Browse Rooms"
5. Filter and find a room
6. Click "Apply Now"
7. View application status
8. Check notifications

### As Admin:
1. Go to: `http://localhost:8080/Hstler/admin-login.jsp`
2. Login with: `admin@hostel.com / admin`
3. View dashboard statistics
4. Manage applications, rooms, students
5. Send notifications to students
6. Review system activity

---

## 🎨 UI/UX Highlights

- **Dark Mode:** Modern dark theme with neon gradient accents
- **Responsive Design:** Works on mobile, tablet, and desktop
- **Smooth Animations:** Hover effects, transitions, and scroll animations
- **Intuitive Navigation:** Clear menu structure and sidebar
- **Real-time Feedback:** Alerts, toasts, and notifications
- **Accessible Forms:** Validation, error messages, helpful hints
- **Scroll Navigation:** Floating buttons for easy page scrolling (New!)

---

## 🔒 Security Features

- ✓ Session-based authentication
- ✓ Password hashing (SHA-256, bcrypt recommended)
- ✓ CSRF protection
- ✓ SQL injection prevention (prepared statements)
- ✓ XSS protection (HTML escaping)
- ✓ Input validation
- ✓ Role-based access control

---

## 📝 Database Credentials

Default MySQL credentials (if using default setup):
- **User:** `root`
- **Password:** (your MySQL root password)
- **Database:** `hostel_db`
- **Host:** `localhost`
- **Port:** `3306`

If you need to change credentials, update the DBConnection class in the compiled classes folder.

---

## 🚦 Service Control

### Start Services
```cmd
# Start MySQL
net start MySQL80

# Start Tomcat (from bin directory)
startup.bat

# Or use the quick start script
double-click START.bat
```

### Stop Services
```cmd
# Stop Tomcat
shutdown.bat

# Stop MySQL
net stop MySQL80
```

### Check Service Status
```cmd
# Check if services are running
tasklist | find "mysqld"         (MySQL)
tasklist | find "tomcat"         (Tomcat)
```

---

## 📞 Support & Documentation

- **Setup Guide:** `http://localhost:8080/Hstler/SETUP_GUIDE.html`
- **Database Test:** `http://localhost:8080/Hstler/test-db.jsp`
- **Logs Directory:** `c:\Apache\apache-tomcat-10.1.50\logs\`
- **Tomcat Console:** Check terminal for error messages

---

## 🎯 Performance Tips

1. **Database Optimization:**
   - Indexes on frequently queried columns
   - Foreign key relationships
   - Proper connection pooling

2. **Frontend Optimization:**
   - CSS minified
   - Lazy loading for images
   - Efficient JavaScript

3. **Server Configuration:**
   - Appropriate JVM memory settings
   - Connection pool sizing
   - Session management

---

## 🔄 Updates & Maintenance

### To add a new hostel:
1. Login as admin
2. Go to "Manage Hostels"
3. Click "Add Hostel"
4. Fill in details and save

### To reset database:
```cmd
mysql -u root -p -e "DROP DATABASE hostel_db; CREATE DATABASE hostel_db;"
mysql -u root -p < database/setup-complete.sql
```

### To backup database:
```cmd
mysqldump -u root -p hostel_db > backup.sql
```

---

## 📊 Application Statistics

The home page displays live statistics from the database:
- Total registered students
- Active hostels
- Available rooms
- Total applications submitted

These update automatically as data changes.

---

## 🎉 Ready to Use!

Your HostelHub application is now fully configured with:
- ✅ Real MySQL database with 4 hostels and 12 rooms
- ✅ Sample student and admin accounts
- ✅ Complete feature set for both students and admins
- ✅ Scroll navigation for better UX
- ✅ All bugs fixed and optimized

**Start with:** `Double-click START.bat` or manually follow the Quick Start guide.

---

**Version:** 1.0  
**Last Updated:** 2024  
**Status:** ✓ Production Ready
