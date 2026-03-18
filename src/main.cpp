#include <QApplication>
#include <QCommandLineParser>

#include "mainwindow.h"

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("Iapetus"));
    app.setApplicationDisplayName(QStringLiteral("Iapetus – XRF Control Interface"));
    app.setOrganizationName(QStringLiteral("Bruker-Amics"));
    app.setOrganizationDomain(QStringLiteral("bruker.com"));
    app.setApplicationVersion(QStringLiteral("0.1.0"));

    QCommandLineParser parser;
    parser.setApplicationDescription(
        QStringLiteral("Open-source XRF instrument control UI (Qt front-end + Python gRPC back-end)"));
    parser.addHelpOption();
    parser.addVersionOption();

    QCommandLineOption hostOption(
        QStringList{QStringLiteral("H"), QStringLiteral("host")},
        QStringLiteral("gRPC server host (default: localhost)"),
        QStringLiteral("host"),
        QStringLiteral("localhost"));

    QCommandLineOption portOption(
        QStringList{QStringLiteral("p"), QStringLiteral("port")},
        QStringLiteral("gRPC server port (default: 50051)"),
        QStringLiteral("port"),
        QStringLiteral("50051"));

    parser.addOption(hostOption);
    parser.addOption(portOption);
    parser.process(app);

    const QString host = parser.value(hostOption);
    const int     port = parser.value(portOption).toInt();

    MainWindow window(host, port);

    window.show();
    return app.exec();
}
