#pragma once

// Config: JSON configuration loader for iapetus.
// Reads config.json and provides backend connection settings and GUI settings.
// Default location: /etc/iapetus/config.json (Linux) or alongside executable (Windows/dev).

#include <QObject>
#include <QString>

class Config : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString backendHost READ backendHost WRITE setBackendHost NOTIFY backendHostChanged)
    Q_PROPERTY(int backendPort READ backendPort WRITE setBackendPort NOTIFY backendPortChanged)
    Q_PROPERTY(int reconnectIntervalMs READ reconnectIntervalMs CONSTANT)
    Q_PROPERTY(bool fullscreen READ fullscreen CONSTANT)
    Q_PROPERTY(bool kiosk READ kiosk CONSTANT)
    Q_PROPERTY(QString theme READ theme CONSTANT)
    Q_PROPERTY(QString language READ language CONSTANT)

public:
    explicit Config(const QString &configPath = QString(), QObject *parent = nullptr);
    ~Config() override;

    // Backend settings
    QString backendHost() const;
    int backendPort() const;
    int reconnectIntervalMs() const;

    // GUI settings
    bool fullscreen() const;
    bool kiosk() const;
    QString theme() const;
    QString language() const;

    // Command-line overrides
    void setFullscreen(bool enabled);
    void setKiosk(bool enabled);
    void setBackendAddress(const QString &address);
    void setBackendHost(const QString &host);
    void setBackendPort(int port);

signals:
    void backendHostChanged();
    void backendPortChanged();

private:
    void loadFromFile(const QString &path);
    void applyDefaults();

    // Backend
    QString m_backendHost = "127.0.0.1";
    int m_backendPort = 8100;
    int m_reconnectIntervalMs = 5000;

    // GUI
    bool m_fullscreen = false;
    bool m_kiosk = false;
    QString m_theme = "dark";
    QString m_language = "en";
};
