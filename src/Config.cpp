// Config: JSON configuration loader for iapetus.

#include "Config.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

Config::Config(const QString &configPath, QObject *parent)
    : QObject(parent)
{
    applyDefaults();

    if (!configPath.isEmpty()) {
        loadFromFile(configPath);
    } else {
        // Search default locations
        QStringList searchPaths = {
            QCoreApplication::applicationDirPath() + "/config.json",
#ifdef Q_OS_LINUX
            "/etc/iapetus/config.json",
#endif
        };

        for (const QString &path : searchPaths) {
            if (QFile::exists(path)) {
                loadFromFile(path);
                break;
            }
        }
    }
}

Config::~Config() = default;

QString Config::backendHost() const { return m_backendHost; }
int Config::backendPort() const { return m_backendPort; }
int Config::reconnectIntervalMs() const { return m_reconnectIntervalMs; }
bool Config::fullscreen() const { return m_fullscreen; }
bool Config::kiosk() const { return m_kiosk; }
QString Config::theme() const { return m_theme; }
QString Config::language() const { return m_language; }

void Config::setFullscreen(bool enabled)
{
    m_fullscreen = enabled;
}

void Config::setKiosk(bool enabled)
{
    m_kiosk = enabled;
}

void Config::setBackendAddress(const QString &address)
{
    // Parse "host:port" format
    int colonIndex = address.lastIndexOf(':');
    if (colonIndex > 0) {
        setBackendHost(address.left(colonIndex));
        bool ok = false;
        int port = address.mid(colonIndex + 1).toInt(&ok);
        if (ok && port > 0 && port <= 65535) {
            setBackendPort(port);
        }
    } else {
        setBackendHost(address);
    }
}

void Config::setBackendHost(const QString &host)
{
    if (m_backendHost != host) {
        m_backendHost = host;
        emit backendHostChanged();
    }
}

void Config::setBackendPort(int port)
{
    if (m_backendPort != port && port > 0 && port <= 65535) {
        m_backendPort = port;
        emit backendPortChanged();
    }
}

void Config::loadFromFile(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        // TODO: Log warning that config file could not be opened
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (!doc.isObject()) {
        return;
    }

    QJsonObject root = doc.object();

    // Backend settings
    QJsonObject backend = root.value("backend").toObject();
    if (!backend.isEmpty()) {
        if (backend.contains("host")) {
            m_backendHost = backend.value("host").toString(m_backendHost);
        }
        if (backend.contains("port")) {
            m_backendPort = backend.value("port").toInt(m_backendPort);
        }
        if (backend.contains("reconnectIntervalMs")) {
            m_reconnectIntervalMs = backend.value("reconnectIntervalMs").toInt(m_reconnectIntervalMs);
        }
    }

    // GUI settings
    QJsonObject gui = root.value("gui").toObject();
    if (!gui.isEmpty()) {
        if (gui.contains("fullscreen")) {
            m_fullscreen = gui.value("fullscreen").toBool(m_fullscreen);
        }
        if (gui.contains("kiosk")) {
            m_kiosk = gui.value("kiosk").toBool(m_kiosk);
        }
        if (gui.contains("theme")) {
            m_theme = gui.value("theme").toString(m_theme);
        }
        if (gui.contains("language")) {
            m_language = gui.value("language").toString(m_language);
        }
    }
}

void Config::applyDefaults()
{
    m_backendHost = "127.0.0.1";
    m_backendPort = 8100;
    m_reconnectIntervalMs = 5000;
    m_fullscreen = false;
    m_kiosk = false;
    m_theme = "dark";
    m_language = "en";
}
