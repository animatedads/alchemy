/*----------------------------------------------------------------------------*/
/* ood3d_qt.cpp -- the Linux host of ood3d: views over the controls of       */
/* ooDialog's Qt6 renderer (oodqt), drawn by the core with SOKOL_GLCORE.      */
/*                                                                            */
/* It uses public Qt only and changes nothing in oodqt:                       */
/*  - Qt runs on oodqt's thread.  Every call here is run there               */
/*    (QMetaObject::invokeMethod, blocking), as oodqt runs its own.           */
/*  - One offscreen GL context draws every view into one framebuffer; each   */
/*    view is a plain QWidget laid over the control, showing the frame it    */
/*    was last given.  The same shape as the browser host.                   */
/*  - A control's widget is found by its title-bar dialog and by the global  */
/*    rectangle that oodqt's own "rect" op answered for it, matched with     */
/*    QWidget::mapToGlobal, which is how oodqt computed it.                   */
/*  - The view takes no mouse input: the control under it keeps the mouse.   */
/*                                                                            */
/* ooRexx: ood3dqt_call(name, payload) -> string, payload fields joined by   */
/* hex 1F.  Names: exec, attach, detach, present, pick, pixel, stats.        */
/*                                                                            */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.5).                          */
/* Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0.          */
/*----------------------------------------------------------------------------*/
#include <QApplication>
#include <QWidget>
#include <QPainter>
#include <QImage>
#include <QPointer>
#include <QThread>
#include <QOpenGLContext>
#include <QOffscreenSurface>
#include <QSurfaceFormat>
#include <QEvent>
#include <QOpenGLExtraFunctions>
#include <map>
#include <vector>
#include <oorexxapi.h>

extern "C" {
#include "ood3d.h"
}

namespace {

const QChar FS(0x1F);

/* A view: a transparent-to-the-mouse widget over a control, showing its last frame. */
class Ood3dView : public QWidget {
public:
    int vp = 0;
    QImage frame;
    explicit Ood3dView(QWidget *over) : QWidget(over) {
        setObjectName("ood3d-view");
        setAttribute(Qt::WA_TransparentForMouseEvents);
        setAttribute(Qt::WA_NoSystemBackground);
        setGeometry(over->rect());
        over->installEventFilter(this);
        show();
        raise();
    }
protected:
    void paintEvent(QPaintEvent *) override {
        if (frame.isNull()) return;
        QPainter p(this);
        p.drawImage(rect(), frame);
    }
    bool eventFilter(QObject *o, QEvent *e) override {      // follow the control's size
        if (o == parent() && e->type() == QEvent::Resize) setGeometry(static_cast<QWidget *>(o)->rect());
        return false;
    }
};

QOpenGLContext *glc = nullptr;
QOffscreenSurface *surface = nullptr;
GLuint fbo = 0, colourRb = 0, depthRb = 0;
int fboW = 0, fboH = 0;
bool ready = false;
QString failure;
int nextHandle = 0;
std::map<int, QPointer<Ood3dView>> views;

bool current() { return glc && surface && glc->makeCurrent(surface); }

/* The context, the core and the framebuffer: made once, on the Qt thread. */
bool setUp() {
    if (ready) return true;
    if (!failure.isEmpty()) return false;
    QSurfaceFormat f;
    f.setRenderableType(QSurfaceFormat::OpenGL);
    f.setVersion(4, 1);
    f.setProfile(QSurfaceFormat::CoreProfile);
    f.setDepthBufferSize(24);
    f.setStencilBufferSize(8);
    surface = new QOffscreenSurface();
    surface->setFormat(f);
    surface->create();
    glc = new QOpenGLContext();
    glc->setFormat(f);
    if (!glc->create()) { failure = "no OpenGL 4.1 core context"; return false; }
    if (!current()) { failure = "the OpenGL context could not be made current"; return false; }
    if (!ood3d_init()) { failure = QString("the renderer did not start: ") + ood3d_lastlog(); return false; }
    ready = true;
    return true;
}

/* The framebuffer the views are drawn in: grown, never shrunk. */
void fboFit(int w, int h) {
    QOpenGLExtraFunctions *gl = glc->extraFunctions();
    if (fbo && w <= fboW && h <= fboH) return;
    fboW = std::max(w, fboW); fboH = std::max(h, fboH);
    if (!fbo) { gl->glGenFramebuffers(1, &fbo); gl->glGenRenderbuffers(1, &colourRb); gl->glGenRenderbuffers(1, &depthRb); }
    gl->glBindFramebuffer(GL_FRAMEBUFFER, fbo);
    gl->glBindRenderbuffer(GL_RENDERBUFFER, colourRb);
    gl->glRenderbufferStorage(GL_RENDERBUFFER, GL_RGBA8, fboW, fboH);
    gl->glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, colourRb);
    gl->glBindRenderbuffer(GL_RENDERBUFFER, depthRb);
    gl->glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH24_STENCIL8, fboW, fboH);
    gl->glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_STENCIL_ATTACHMENT, GL_RENDERBUFFER, depthRb);
}

/* The control: a widget of a dialog titled `title` (any, if none has it) whose global rectangle
   is `rect`.  The outermost such widget is taken; views are passed over. */
QWidget *findControl(const QString &title, const QRect &rect) {
    QList<QWidget *> tops;
    for (QWidget *t : QApplication::topLevelWidgets()) if (t->windowTitle() == title) tops.append(t);
    if (tops.isEmpty()) tops = QApplication::topLevelWidgets();
    for (int k = tops.size() - 1; k >= 0; k--) {                // the newest dialog first
        QList<QWidget *> queue{ tops[k] };
        while (!queue.isEmpty()) {
            QWidget *w = queue.takeFirst();
            if (w != tops[k] && w->objectName() != "ood3d-view" && w->size() == rect.size()
                && w->mapToGlobal(QPoint(0, 0)) == rect.topLeft()) return w;
            for (QObject *o : w->children()) {
                auto *c = qobject_cast<QWidget *>(o);
                if (c && !c->isWindow()) queue.append(c);
            }
        }
    }
    return nullptr;
}

QString call(const QString &name, const QString &payload) {
    const QStringList a = payload.split(FS);
    auto arg = [&](int i) { return i < a.size() ? a[i] : QString(); };
    if (!setUp()) return "ERR renderer: " + failure;
    if (!current()) return "ERR renderer: the OpenGL context could not be made current";

    if (name == "exec") return QString::fromUtf8(ood3d_exec(payload.toUtf8().constData()));

    if (name == "attach") {                               // vp, title, "l t r b" (global, from oodqt's rect op)
        const QStringList r = arg(2).split(' ', Qt::SkipEmptyParts);
        if (r.size() != 4) return "ERR attach: the rectangle needs four numbers";
        const QRect want(QPoint(r[0].toInt(), r[1].toInt()), QPoint(r[2].toInt() - 1, r[3].toInt() - 1));
        QWidget *w = findControl(arg(1), want);
        if (!w) return "ERR attach: no control at " + arg(2) + " in a dialog titled '" + arg(1) + "'";
        auto *v = new Ood3dView(w);
        v->vp = arg(0).toInt();
        views[++nextHandle] = v;
        return QString::number(nextHandle);
    }
    if (name == "detach") {
        auto it = views.find(arg(0).toInt());
        if (it == views.end()) return "0";
        if (it->second) delete it->second.data();
        views.erase(it);
        return "1";
    }
    if (name == "present") {                              // vp: draw it on every control that shows it
        const int vp = arg(0).toInt();
        int n = 0;
        for (auto it = views.begin(); it != views.end();) {
            if (!it->second) { it = views.erase(it); continue; }   // gone with its dialog
            Ood3dView *v = it->second.data();
            ++it;
            if (v->vp != vp) continue;
            const qreal dpr = v->devicePixelRatioF();
            const int w = std::max(1, qRound(v->width() * dpr)), h = std::max(1, qRound(v->height() * dpr));
            fboFit(w, h);
            ood3d_render(vp, w, h, fbo);
            QOpenGLExtraFunctions *gl = glc->extraFunctions();
            QImage img(w, h, QImage::Format_RGBA8888);
            gl->glBindFramebuffer(GL_FRAMEBUFFER, fbo);
            gl->glPixelStorei(GL_PACK_ALIGNMENT, 4);
            gl->glReadPixels(0, 0, w, h, GL_RGBA, GL_UNSIGNED_BYTE, img.bits());
            v->frame = img.mirrored(false, true);             // GL rows run bottom up
            v->frame.setDevicePixelRatio(dpr);
            v->update();
            n++;
        }
        return QString::number(n);
    }
    if (name == "pick") return QString::fromUtf8(ood3d_pick(arg(0).toInt(), arg(1).toFloat(), arg(2).toFloat(), arg(3).toInt(), arg(4).toInt()));
    if (name == "pixel") {                                // handle, x, y in the control's client pixels: "r g b"
        auto it = views.find(arg(0).toInt());
        if (it == views.end() || !it->second || it->second->frame.isNull()) return "";
        const QImage &f = it->second->frame;
        const qreal dpr = f.devicePixelRatio();
        const QColor c = f.pixelColor(qBound(0, qRound(arg(1).toDouble() * dpr), f.width() - 1), qBound(0, qRound(arg(2).toDouble() * dpr), f.height() - 1));
        return QString("%1 %2 %3").arg(c.red()).arg(c.green()).arg(c.blue());
    }
    if (name == "stats") return QString::fromUtf8(ood3d_stats());
    if (name == "version") return QString::fromUtf8(ood3d_version());
    return "ERR unknown call " + name;
}

QString onQt(const QString &n, const QString &p) {
    QCoreApplication *app = QCoreApplication::instance();
    if (!app) return "ERR renderer: Qt is not running (ooDialog's Qt6 renderer starts it with the first dialog)";
    if (QThread::currentThread() == app->thread()) return call(n, p);
    QString result;
    QMetaObject::invokeMethod(app, [&] { result = call(n, p); }, Qt::BlockingQueuedConnection);
    return result;
}

}  // namespace

RexxRoutine2(RexxStringObject, ood3dqt_call, CSTRING, name, RexxStringObject, payload)
{
    const QString p = QString::fromUtf8(context->StringData(payload), (int)context->StringLength(payload));
    const QByteArray out = onQt(QString::fromUtf8(name), p).toUtf8();
    return context->NewString(out.constData(), out.size());
}

RexxRoutineEntry ood3dqt_routines[] = {
    REXX_TYPED_ROUTINE(ood3dqt_call, ood3dqt_call),
    REXX_LAST_ROUTINE()
};

RexxPackageEntry ood3dqt_package_entry = {
    STANDARD_PACKAGE_HEADER
    REXX_INTERPRETER_5_0_0,
    "ood3dqt",
    OOD3D_VERSION,
    NULL,
    NULL,
    ood3dqt_routines,
    NULL
};

OOREXX_GET_PACKAGE(ood3dqt);
