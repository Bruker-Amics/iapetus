// Config: JSON configuration loader + user preferences for iapetus.

#include "Config.h"

#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

Config::Config(const QString &configPath, QObject *parent)
    : QObject(parent)
{
    applyDefaults();

    if (!configPath.isEmpty()) {
        m_configPath = configPath;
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
                m_configPath = path;
                loadFromFile(path);
                break;
            }
        }

        // If no config found, use app dir as base for preferences
        if (m_configPath.isEmpty()) {
            m_configPath = QCoreApplication::applicationDirPath() + "/config.json";
        }
    }

    // Load user preferences from preferences.json (alongside config.json)
    loadPreferences();
}

Config::~Config() = default;

// --- Networking getters ---

QString Config::backendHost() const { return m_backendHost; }
int Config::backendPort() const { return m_backendPort; }
int Config::reconnectIntervalMs() const { return m_reconnectIntervalMs; }
bool Config::fullscreen() const { return m_fullscreen; }
bool Config::kiosk() const { return m_kiosk; }
QString Config::language() const { return m_language; }

// --- Backend process getters/setters ---

QString Config::backendDir() const { return m_backendDir; }
void Config::setBackendDir(const QString &dir)
{
    if (m_backendDir != dir) {
        m_backendDir = dir;
        emit backendDirChanged();
    }
}

QString Config::pythonPath() const { return m_pythonPath; }
void Config::setPythonPath(const QString &path)
{
    if (m_pythonPath != path) {
        m_pythonPath = path;
        emit pythonPathChanged();
    }
}

QString Config::backendConfigFile() const { return m_backendConfigFile; }
void Config::setBackendConfigFile(const QString &file)
{
    if (m_backendConfigFile != file) {
        m_backendConfigFile = file;
        emit backendConfigFileChanged();
    }
}

// --- User preference getters/setters (each auto-saves) ---

#define PREF_SETTER(Type, member, signal) \
    if (member != v) { member = v; emit signal(); savePreferences(); }

bool Config::darkMode() const { return m_darkMode; }
void Config::setDarkMode(bool v) { PREF_SETTER(bool, m_darkMode, darkModeChanged) }

bool Config::onScreenKeyboardEnabled() const { return m_onScreenKeyboardEnabled; }
void Config::setOnScreenKeyboardEnabled(bool v) { PREF_SETTER(bool, m_onScreenKeyboardEnabled, onScreenKeyboardEnabledChanged) }

bool Config::userFeedbackButtons() const { return m_userFeedbackButtons; }
void Config::setUserFeedbackButtons(bool v) { PREF_SETTER(bool, m_userFeedbackButtons, userFeedbackButtonsChanged) }

int Config::defaultDuration() const { return m_defaultDuration; }
void Config::setDefaultDuration(int v) { PREF_SETTER(int, m_defaultDuration, defaultDurationChanged) }

int Config::defaultMethodId() const { return m_defaultMethodId; }
void Config::setDefaultMethodId(int v) { PREF_SETTER(int, m_defaultMethodId, defaultMethodIdChanged) }

QVariantMap Config::elementColorMap() const { return m_elementColorMap; }
void Config::setElementColorMap(const QVariantMap &v)
{
    if (m_elementColorMap != v) {
        m_elementColorMap = v;
        emit elementColorMapChanged();
        savePreferences();
    }
}

QVariantList Config::selectedElements() const { return m_selectedElements; }
void Config::setSelectedElements(const QVariantList &v)
{
    if (m_selectedElements != v) {
        m_selectedElements = v;
        emit selectedElementsChanged();
        savePreferences();
    }
}

bool Config::spectrumLogScale() const { return m_spectrumLogScale; }
void Config::setSpectrumLogScale(bool v) { PREF_SETTER(bool, m_spectrumLogScale, spectrumLogScaleChanged) }

bool Config::spectrumShowMarkers() const { return m_spectrumShowMarkers; }
void Config::setSpectrumShowMarkers(bool v) { PREF_SETTER(bool, m_spectrumShowMarkers, spectrumShowMarkersChanged) }

bool Config::trendsShowMinMax() const { return m_trendsShowMinMax; }
void Config::setTrendsShowMinMax(bool v) { PREF_SETTER(bool, m_trendsShowMinMax, trendsShowMinMaxChanged) }

bool Config::trendsShowPoints() const { return m_trendsShowPoints; }
void Config::setTrendsShowPoints(bool v) { PREF_SETTER(bool, m_trendsShowPoints, trendsShowPointsChanged) }

bool Config::trendsShowPassFail() const { return m_trendsShowPassFail; }
void Config::setTrendsShowPassFail(bool v) { PREF_SETTER(bool, m_trendsShowPassFail, trendsShowPassFailChanged) }

#undef PREF_SETTER

// --- Command-line overrides ---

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

// --- File I/O ---

void Config::loadFromFile(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        qWarning() << "Config: could not open config file:" << path;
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

    // Backend process settings
    QJsonObject process = root.value("process").toObject();
    if (!process.isEmpty()) {
        if (process.contains("backendDir")) {
            m_backendDir = process.value("backendDir").toString(m_backendDir);
        }
        if (process.contains("pythonPath")) {
            m_pythonPath = process.value("pythonPath").toString(m_pythonPath);
        }
        if (process.contains("configFile")) {
            m_backendConfigFile = process.value("configFile").toString(m_backendConfigFile);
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
        if (gui.contains("language")) {
            m_language = gui.value("language").toString(m_language);
        }
    }
}

QString Config::preferencesPath() const
{
    // preferences.json lives alongside config.json
    QFileInfo configInfo(m_configPath);
    return configInfo.absolutePath() + "/preferences.json";
}

void Config::loadPreferences()
{
    QString path = preferencesPath();
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return; // No preferences file yet; use defaults
    }

    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (!doc.isObject()) {
        return;
    }

    QJsonObject root = doc.object();

    m_darkMode = root.value("darkMode").toBool(m_darkMode);
    m_onScreenKeyboardEnabled = root.value("onScreenKeyboardEnabled").toBool(m_onScreenKeyboardEnabled);
    m_userFeedbackButtons = root.value("userFeedbackButtons").toBool(m_userFeedbackButtons);
    m_defaultDuration = root.value("defaultDuration").toInt(m_defaultDuration);
    m_defaultMethodId = root.value("defaultMethodId").toInt(m_defaultMethodId);
    m_spectrumLogScale = root.value("spectrumLogScale").toBool(m_spectrumLogScale);
    m_spectrumShowMarkers = root.value("spectrumShowMarkers").toBool(m_spectrumShowMarkers);
    m_trendsShowMinMax = root.value("trendsShowMinMax").toBool(m_trendsShowMinMax);
    m_trendsShowPoints = root.value("trendsShowPoints").toBool(m_trendsShowPoints);
    m_trendsShowPassFail = root.value("trendsShowPassFail").toBool(m_trendsShowPassFail);

    // Element color map
    QJsonObject colors = root.value("elementColorMap").toObject();
    m_elementColorMap.clear();
    for (auto it = colors.begin(); it != colors.end(); ++it) {
        m_elementColorMap[it.key()] = it.value().toString();
    }

    // Selected elements
    QJsonArray elems = root.value("selectedElements").toArray();
    m_selectedElements.clear();
    for (const auto &e : elems) {
        m_selectedElements.append(e.toString());
    }

    // Backend process settings (also persisted here for dev convenience)
    if (root.contains("backendDir")) {
        m_backendDir = root.value("backendDir").toString(m_backendDir);
    }
    if (root.contains("pythonPath")) {
        m_pythonPath = root.value("pythonPath").toString(m_pythonPath);
    }
    if (root.contains("backendConfigFile")) {
        m_backendConfigFile = root.value("backendConfigFile").toString(m_backendConfigFile);
    }

    qInfo() << "Config: loaded preferences from" << path;
}

void Config::savePreferences()
{
    QJsonObject root;
    root["darkMode"] = m_darkMode;
    root["onScreenKeyboardEnabled"] = m_onScreenKeyboardEnabled;
    root["userFeedbackButtons"] = m_userFeedbackButtons;
    root["defaultDuration"] = m_defaultDuration;
    root["defaultMethodId"] = m_defaultMethodId;
    root["spectrumLogScale"] = m_spectrumLogScale;
    root["spectrumShowMarkers"] = m_spectrumShowMarkers;
    root["trendsShowMinMax"] = m_trendsShowMinMax;
    root["trendsShowPoints"] = m_trendsShowPoints;
    root["trendsShowPassFail"] = m_trendsShowPassFail;

    // Element color map
    QJsonObject colors;
    for (auto it = m_elementColorMap.constBegin(); it != m_elementColorMap.constEnd(); ++it) {
        colors[it.key()] = it.value().toString();
    }
    root["elementColorMap"] = colors;

    // Selected elements
    QJsonArray elems;
    for (const auto &e : m_selectedElements) {
        elems.append(e.toString());
    }
    root["selectedElements"] = elems;

    // Backend process (dev convenience)
    if (!m_backendDir.isEmpty()) {
        root["backendDir"] = m_backendDir;
    }
    if (m_pythonPath != "python") {
        root["pythonPath"] = m_pythonPath;
    }
    if (m_backendConfigFile != "config.yaml") {
        root["backendConfigFile"] = m_backendConfigFile;
    }

    // Write atomically via temp file
    QString path = preferencesPath();
    QString tmpPath = path + ".tmp";
    QFile file(tmpPath);
    if (!file.open(QIODevice::WriteOnly)) {
        qWarning() << "Config: could not save preferences to" << tmpPath;
        return;
    }
    file.write(QJsonDocument(root).toJson(QJsonDocument::Indented));
    file.close();

    // Atomic rename
    QFile::remove(path);
    QFile::rename(tmpPath, path);
}

bool Config::saveTextToFile(const QUrl &fileUrl, const QString &text)
{
    QString path = fileUrl.toLocalFile();
    if (path.isEmpty()) {
        path = fileUrl.toString();
    }
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        qWarning() << "Config::saveTextToFile: could not open" << path;
        return false;
    }
    file.write(text.toUtf8());
    file.close();
    return true;
}

void Config::applyDefaults()
{
    m_backendHost = "127.0.0.1";
    m_backendPort = 8100;
    m_reconnectIntervalMs = 5000;
    m_fullscreen = false;
    m_kiosk = false;
    m_language = "en";
}
