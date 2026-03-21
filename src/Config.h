#pragma once

// Config: JSON configuration loader + user preferences for iapetus.
// Reads config.json for backend/GUI settings, and preferences.json for
// user preferences that persist across restarts.
//
// config.json: backend host/port, GUI mode, backend process settings
// preferences.json: darkMode, element colors, measurement defaults, etc.

#include <QObject>
#include <QString>
#include <QUrl>
#include <QVariantMap>
#include <QVariantList>

class Config : public QObject
{
    Q_OBJECT

    // --- Networking (config.json) ---
    Q_PROPERTY(QString backendHost READ backendHost WRITE setBackendHost NOTIFY backendHostChanged)
    Q_PROPERTY(int backendPort READ backendPort WRITE setBackendPort NOTIFY backendPortChanged)
    Q_PROPERTY(int reconnectIntervalMs READ reconnectIntervalMs CONSTANT)
    Q_PROPERTY(bool fullscreen READ fullscreen CONSTANT)
    Q_PROPERTY(bool kiosk READ kiosk CONSTANT)
    Q_PROPERTY(QString language READ language CONSTANT)

    // --- Backend process (config.json) ---
    Q_PROPERTY(QString backendDir READ backendDir WRITE setBackendDir NOTIFY backendDirChanged)
    Q_PROPERTY(QString pythonPath READ pythonPath WRITE setPythonPath NOTIFY pythonPathChanged)
    Q_PROPERTY(QString backendConfigFile READ backendConfigFile WRITE setBackendConfigFile NOTIFY backendConfigFileChanged)

    // --- User preferences (preferences.json) ---
    Q_PROPERTY(bool darkMode READ darkMode WRITE setDarkMode NOTIFY darkModeChanged)
    Q_PROPERTY(bool onScreenKeyboardEnabled READ onScreenKeyboardEnabled WRITE setOnScreenKeyboardEnabled NOTIFY onScreenKeyboardEnabledChanged)
    Q_PROPERTY(bool userFeedbackButtons READ userFeedbackButtons WRITE setUserFeedbackButtons NOTIFY userFeedbackButtonsChanged)
    Q_PROPERTY(int defaultDuration READ defaultDuration WRITE setDefaultDuration NOTIFY defaultDurationChanged)
    Q_PROPERTY(int defaultMethodId READ defaultMethodId WRITE setDefaultMethodId NOTIFY defaultMethodIdChanged)
    Q_PROPERTY(QVariantMap elementColorMap READ elementColorMap WRITE setElementColorMap NOTIFY elementColorMapChanged)
    Q_PROPERTY(QVariantList selectedElements READ selectedElements WRITE setSelectedElements NOTIFY selectedElementsChanged)
    Q_PROPERTY(bool spectrumLogScale READ spectrumLogScale WRITE setSpectrumLogScale NOTIFY spectrumLogScaleChanged)
    Q_PROPERTY(bool spectrumShowMarkers READ spectrumShowMarkers WRITE setSpectrumShowMarkers NOTIFY spectrumShowMarkersChanged)
    Q_PROPERTY(bool trendsShowMinMax READ trendsShowMinMax WRITE setTrendsShowMinMax NOTIFY trendsShowMinMaxChanged)
    Q_PROPERTY(bool trendsShowPoints READ trendsShowPoints WRITE setTrendsShowPoints NOTIFY trendsShowPointsChanged)
    Q_PROPERTY(bool trendsShowPassFail READ trendsShowPassFail WRITE setTrendsShowPassFail NOTIFY trendsShowPassFailChanged)

public:
    explicit Config(const QString &configPath = QString(), QObject *parent = nullptr);
    ~Config() override;

    // --- Networking ---
    QString backendHost() const;
    int backendPort() const;
    int reconnectIntervalMs() const;
    bool fullscreen() const;
    bool kiosk() const;
    QString language() const;

    // --- Backend process ---
    QString backendDir() const;
    void setBackendDir(const QString &dir);
    QString pythonPath() const;
    void setPythonPath(const QString &path);
    QString backendConfigFile() const;
    void setBackendConfigFile(const QString &file);

    // --- User preferences ---
    bool darkMode() const;
    void setDarkMode(bool v);
    bool onScreenKeyboardEnabled() const;
    void setOnScreenKeyboardEnabled(bool v);
    bool userFeedbackButtons() const;
    void setUserFeedbackButtons(bool v);
    int defaultDuration() const;
    void setDefaultDuration(int v);
    int defaultMethodId() const;
    void setDefaultMethodId(int v);
    QVariantMap elementColorMap() const;
    void setElementColorMap(const QVariantMap &v);
    QVariantList selectedElements() const;
    void setSelectedElements(const QVariantList &v);
    bool spectrumLogScale() const;
    void setSpectrumLogScale(bool v);
    bool spectrumShowMarkers() const;
    void setSpectrumShowMarkers(bool v);
    bool trendsShowMinMax() const;
    void setTrendsShowMinMax(bool v);
    bool trendsShowPoints() const;
    void setTrendsShowPoints(bool v);
    bool trendsShowPassFail() const;
    void setTrendsShowPassFail(bool v);

    // Command-line overrides
    void setFullscreen(bool enabled);
    void setKiosk(bool enabled);
    void setBackendAddress(const QString &address);
    void setBackendHost(const QString &host);
    void setBackendPort(int port);

    // Save preferences to disk (called from QML when settings change)
    Q_INVOKABLE void savePreferences();

    // Save arbitrary text to a file (used by message traffic Save button)
    Q_INVOKABLE bool saveTextToFile(const QUrl &fileUrl, const QString &text);

signals:
    void backendHostChanged();
    void backendPortChanged();
    void backendDirChanged();
    void pythonPathChanged();
    void backendConfigFileChanged();
    void darkModeChanged();
    void onScreenKeyboardEnabledChanged();
    void userFeedbackButtonsChanged();
    void defaultDurationChanged();
    void defaultMethodIdChanged();
    void elementColorMapChanged();
    void selectedElementsChanged();
    void spectrumLogScaleChanged();
    void spectrumShowMarkersChanged();
    void trendsShowMinMaxChanged();
    void trendsShowPointsChanged();
    void trendsShowPassFailChanged();

private:
    void loadFromFile(const QString &path);
    void loadPreferences();
    void applyDefaults();
    QString preferencesPath() const;

    QString m_configPath; // Resolved path to config.json (for locating preferences.json)

    // Backend (config.json)
    QString m_backendHost = "127.0.0.1";
    int m_backendPort = 8100;
    int m_reconnectIntervalMs = 5000;

    // GUI mode (config.json / CLI)
    bool m_fullscreen = false;
    bool m_kiosk = false;
    QString m_language = "en";

    // Backend process (config.json)
    QString m_backendDir;
    QString m_pythonPath = "python";
    QString m_backendConfigFile = "config.yaml";

    // User preferences (preferences.json)
    bool m_darkMode = true;
    bool m_onScreenKeyboardEnabled = false;
    bool m_userFeedbackButtons = true;
    int m_defaultDuration = 10;
    int m_defaultMethodId = 1;
    QVariantMap m_elementColorMap;
    QVariantList m_selectedElements;
    bool m_spectrumLogScale = false;
    bool m_spectrumShowMarkers = true;
    bool m_trendsShowMinMax = true;
    bool m_trendsShowPoints = false;
    bool m_trendsShowPassFail = true;
};
