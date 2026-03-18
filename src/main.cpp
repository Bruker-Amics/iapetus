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
#include <QCommandLineParser>
#include <QCommandLineOption>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName("iapetus");
    QGuiApplication::setApplicationVersion("1.0.0");
    QGuiApplication::setOrganizationName("Bruker-Amics");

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

    // Instantiate backend: real (BackendClient) or mock (DemoBackend)
    QObject *backend;
    if (parser.isSet(demoOption)) {
        backend = new DemoBackend(&app);
    } else {
        backend = new BackendClient(config, &app);
    }

    // Create QML engine and set context properties
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("backend", backend);
    engine.rootContext()->setContextProperty("config", &config);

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
    if (!parser.isSet(demoOption)) {
        auto *client = qobject_cast<BackendClient *>(backend);
        if (client) {
            client->connectToBackend();
        }
    }

    return app.exec();
}
