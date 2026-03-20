// iapetus -- Panthalassa Operator GUI
// Entry point: CLI parsing, backend selection, QML engine setup

#include "BackendClient.h"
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

    parser.addOption(demoOption);
    parser.addOption(kioskOption);
    parser.addOption(fullscreenOption);
    parser.addOption(configOption);
    parser.addOption(backendOption);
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

    // Instantiate backend: real (BackendClient) or mock (DemoBackend)
    // Default to demo mode unless --backend is explicitly provided.
    // This ensures running from an IDE without arguments works out of the box.
    bool useDemo = parser.isSet(demoOption)
                   || !parser.isSet(backendOption);
    QObject *backend;
    if (useDemo) {
        backend = new DemoBackend(&app);
    } else {
        backend = new BackendClient(config, &app);
    }

    // Create QML engine and set context properties
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("backend", backend);
    engine.rootContext()->setContextProperty("config", &config);
    engine.rootContext()->setContextProperty("isDemoMode", useDemo);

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

    // Connect to backend on startup (if not in demo mode)
    if (!useDemo) {
        auto *client = qobject_cast<BackendClient *>(backend);
        if (client) {
            client->connectToBackend();
        }
    }

    return app.exec();
}
