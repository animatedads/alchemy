parse version ver; say 'ooRexx:' ver
say 'Python:' .py~import('sys')~version~string
np=.py~import('numpy'); say 'numpy:' np~__version__~string
mp=.py~import('mediapipe'); say 'MediaPipe:' mp~__version__~string
cv=.py~import('cv2'); say 'OpenCV:' cv~__version__~string
sql=.py~import('sqlite3'); con=sql~connect(':memory:'); say 'SQLite:' con~execute('select 6 * 7')~fetchone~string; con~close
::requires 'python.cls'
