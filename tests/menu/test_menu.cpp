#include <QtTest>
#include <QJSEngine>
#include <QSettings>
#include <QTemporaryDir>
#include <QQuickWindow>
#include <QQuickItem>
#include <QQmlComponent>
#include <QQmlEngine>
#include <cmath>
#include <SDL.h>
#include "menusettings.h"

class MenuTests : public QObject
{
    Q_OBJECT
private slots:
    void init() { QSettings().clear(); }
    void preferencesPersist() {
        {
            MenuSettings settings;
            QVERIFY(settings.defaultHost().isEmpty());
            settings.setDefaultHost("stable-uuid/");
        }
        MenuSettings settings;
        QCOMPARE(settings.defaultHost(), QString("stable-uuid/"));
        settings.setDefaultHost("");
        MenuSettings reloaded;
        QVERIFY(reloaded.defaultHost().isEmpty());
    }
    void inputDoesNotGetConsumed() {
        MenuSettings settings;
        settings.setActive(true);
        QQuickWindow window;
        QSignalSpy inputs(&settings, &MenuSettings::userInteraction);
        QTest::keyClick(&window, Qt::Key_Down);
        QCOMPARE(inputs.count(), 1);
        settings.setActive(false);
        QTest::keyClick(&window, Qt::Key_Return);
        QCOMPARE(inputs.count(), 1);
    }
    void startupHostPolicy() {
        QFile file(QStringLiteral("/src/app/gui/StartupHost.js"));
        QVERIFY(file.open(QIODevice::ReadOnly));
        QString source = QString::fromUtf8(file.readAll());
        source.remove(0, source.indexOf('\n') + 1); // QML library pragma
        QJSEngine js;
        QVERIFY(!js.evaluate(source).isError());
        auto result = js.evaluate(R"(
            var a = {hostId:'a/',online:true,paired:true,statusUnknown:false,serverSupported:true};
            var b = {hostId:'b/',online:true,paired:true,statusUnknown:false,serverSupported:true};
            var checks = [];
            checks.push(choose([a,b], 'b/').index === 1 && choose([a,b], 'b/').open);
            checks.push(choose([b,a], 'b/').index === 0); // reordered hosts
            b.name = 'renamed'; checks.push(choose([b], 'b/').open);
            checks.push(choose([a], 'missing/').index === -1);
            checks.push(choose([a], '').index === -1);
            b.online = false; checks.push(!choose([b], 'b/').open);
            b.online = true; b.paired = false; checks.push(!choose([b], 'b/').open);
            b.paired = true; b.statusUnknown = true; checks.push(!choose([b], 'b/').open);
            b.statusUnknown = false; b.serverSupported = false; checks.push(!choose([b], 'b/').open);
            checks.push(choose([a], 'a/tailscale').index === -1);
            checks.push(choose([null,a], 'a/').index === 1);
            checks.every(function(v) { return v; });
        )");
        QVERIFY2(!result.isError(), qPrintable(result.toString()));
        QVERIFY(result.toBool());
    }
};

int main(int argc, char** argv) {
    qputenv("SDL_AUDIODRIVER", "dummy");
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName("StreamLightTests");
    QCoreApplication::setApplicationName("Menu");
    QTemporaryDir settingsDir;
    QSettings::setDefaultFormat(QSettings::IniFormat);
    QSettings::setPath(QSettings::IniFormat, QSettings::UserScope, settingsDir.path());
    MenuTests tests;
    return QTest::qExec(&tests, argc, argv);
}
#include "test_menu.moc"
