// iapetus -- Panthalassa Operator GUI
// Entry point: CLI parsing, backend selection, QML engine setup

#include "BackendClient.h"
#include "BackendProcess.h"
#include "DemoBackend.h"
#include "Config.h"
#include "Models.h"
#include "SpectrumRenderer.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QCommandLineParser>
#include <QCommandLineOption>
#include <QIcon>

int main(int argc, char *argv[])
{
    // Enable Material theme with Hitachi brand colors
    qputenv("QT_QUICK_CONTROLS_MATERIAL_THEME", "Dark");
    qputenv("QT_QUICK_CONTROLS_MATERIAL_ACCENT", "#E4002B");  // Hitachi Red
    qputenv("QT_QUICK_CONTROLS_MATERIAL_PRIMARY", "#E4002B"); // Hitachi Red
    QQuickStyle::setStyle("Material");

    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName("iapetus");
    QGuiApplication::setApplicationVersion("1.1.0");
    QGuiApplication::setOrganizationName("Bruker-Amics");
    app.setWindowIcon(QIcon(QStringLiteral(":/qt/qml/Iapetus/resources/icons/hitachi-symbol.svg")));

    // Command-line argument parsing
    QCommandLineParser parser;
    parser.setApplicationDescription("Panthalassa Operator GUI");
    parser.addHelpOption();
    parser.addVersionOption();

    QCommandLineOption demoOption("demo", "Run in demo mode with built-in mock backend");
    QCommandLineOption kioskOption("kiosk", "Full-screen kiosk mode (no window chrome)");
    QCommandLineOption fullscreenOption("fullscreen", "Full-screen with window chrome");
    QCommandLineOption configOption("config", "Path to config.json", "path");
    QCommandLineOption backendOption("backend", "Override backend address (host:port)", "address");
    QCommandLineOption backendDirOption("backend-dir",
        "Path to clymene project directory (launches backend automatically)", "path");
    QCommandLineOption pythonOption("python", "Path to Python interpreter (default: python)", "path");

    parser.addOption(demoOption);
    parser.addOption(kioskOption);
    parser.addOption(fullscreenOption);
    parser.addOption(configOption);
    parser.addOption(backendOption);
    parser.addOption(backendDirOption);
    parser.addOption(pythonOption);
    parser.process(app);

    // Load configuration
    QString configPath = parser.isSet(configOption)
        ? parser.value(configOption)
        : QString(); // Config will search default locations
    Config config(configPath);

    // Apply command-line overrides
    if (parser.isSet(kioskOption)) {
        config.setKiosk(true);
    }
    if (parser.isSet(fullscreenOption)) {
        config.setFullscreen(true);
    }
    if (parser.isSet(backendOption)) {
        config.setBackendAddress(parser.value(backendOption));
    }
    if (parser.isSet(backendDirOption)) {
        config.setBackendDir(parser.value(backendDirOption));
    }
    if (parser.isSet(pythonOption)) {
        config.setPythonPath(parser.value(pythonOption));
    }

    // Register C++ types with QML
    qRegisterMetaType<Status>("Status");
    qRegisterMetaType<Method>("Method");
    qRegisterMetaType<Element>("Element");
    qRegisterMetaType<SpectrumData>("SpectrumData");
    qRegisterMetaType<MeasurementResult>("MeasurementResult");
    qRegisterMetaType<MeasurementSummary>("MeasurementSummary");
    qRegisterMetaType<ElementTrendPoint>("ElementTrendPoint");
    qRegisterMetaType<Statistics>("Statistics");
    qRegisterMetaType<Progress>("Progress");
    qRegisterMetaType<Fault>("Fault");
    qRegisterMetaType<LogEntry>("LogEntry");
    qRegisterMetaType<UserInfo>("UserInfo");
    qRegisterMetaType<AuditEntry>("AuditEntry");

    // Determine initial mode:
    //   --backend-dir  -> start in real mode, launch clymene process
    //   --backend      -> start in real mode, connect to existing backend
    //   --demo / none  -> start in demo mode (can switch at runtime)
    bool hasBackendDir = !config.backendDir().isEmpty();
    bool hasBackendAddr = parser.isSet(backendOption);
    bool startInDemo = parser.isSet(demoOption)
                       || (!hasBackendAddr && !hasBackendDir);

    // Always create BOTH backends so QML can switch at runtime.
    // The active backend is selected by main.qml's `backend` property
    // based on the `demoMode` flag.
    auto *demoBackend = new DemoBackend(&app);
    auto *backendClient = new BackendClient(config, &app);

    // Backend process manager (lives for app lifetime)
    BackendProcess backendProcess(&app);
    backendProcess.setProjectDir(config.backendDir());
    backendProcess.setPythonPath(config.pythonPath());
    backendProcess.setConfigFile(config.backendConfigFile());

    // Create QML engine and set context properties.
    // NOTE: `backend` is NOT set as a context property here.
    // Instead, main.qml defines a `backend` property that switches
    // between _demoBackend and _backendClient based on demoMode.
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("_demoBackend", demoBackend);
    engine.rootContext()->setContextProperty("_backendClient", backendClient);
    engine.rootContext()->setContextProperty("config", &config);
    engine.rootContext()->setContextProperty("_startInDemo", startInDemo);
    engine.rootContext()->setContextProperty("backendProcess", &backendProcess);

    // Load the root QML file
    const QUrl url(QStringLiteral("qrc:/qt/qml/Iapetus/qml/main.qml"));
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreated,
        &app,
        [url](QObject *obj, const QUrl &objUrl) {
            if (!obj && url == objUrl) {
                QCoreApplication::exit(-1);
            }
        },
        Qt::QueuedConnection);
    engine.load(url);

    // If starting in real mode, kick off the connection
    if (!startInDemo) {
        if (hasBackendDir) {
            // Launch clymene, then connect after it starts
            QObject::connect(&backendProcess, &BackendProcess::started, backendClient, [backendClient]() {
                QTimer::singleShot(2000, backendClient, &BackendClient::connectToBackend);
            });
            backendProcess.start();
        } else if (hasBackendAddr) {
            backendClient->connectToBackend();
        }
    }

    return app.exec();
}
