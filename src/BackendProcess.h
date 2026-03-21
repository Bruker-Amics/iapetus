#pragma once

// BackendProcess: Manages a local clymene Python backend process.
// Launches `python -m clymene --config config.yaml` in a given directory,
// monitors its lifecycle, and auto-restarts on crash.
//
// Designed for development: point iapetus at a clymene source directory
// and it handles the rest.

#include <QObject>
#include <QProcess>
#include <QString>
#include <QTimer>

class BackendProcess : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool running READ isRunning NOTIFY runningChanged)
    Q_PROPERTY(QString projectDir READ projectDir WRITE setProjectDir NOTIFY projectDirChanged)
    Q_PROPERTY(QString pythonPath READ pythonPath WRITE setPythonPath NOTIFY pythonPathChanged)
    Q_PROPERTY(QString configFile READ configFile WRITE setConfigFile NOTIFY configFileChanged)
    Q_PROPERTY(QString lastOutput READ lastOutput NOTIFY outputReceived)

public:
    explicit BackendProcess(QObject *parent = nullptr);
    ~BackendProcess() override;

    bool isRunning() const;

    QString projectDir() const;
    void setProjectDir(const QString &dir);

    QString pythonPath() const;
    void setPythonPath(const QString &path);

    QString configFile() const;
    void setConfigFile(const QString &file);

    QString lastOutput() const;

    Q_INVOKABLE void start();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void restart();

    // Kill any orphaned clymene/jupiter processes listening on known ports
    Q_INVOKABLE void killOrphans(int backendPort = 8100, int jupiterPort = 8080);

signals:
    void runningChanged();
    void projectDirChanged();
    void pythonPathChanged();
    void configFileChanged();
    void outputReceived(const QString &text);
    void processError(const QString &error);
    void started();
    void stopped(int exitCode);

private slots:
    void onProcessStarted();
    void onProcessFinished(int exitCode, QProcess::ExitStatus exitStatus);
    void onProcessError(QProcess::ProcessError error);
    void onReadyReadStdout();
    void onReadyReadStderr();

private:
    QProcess m_process;
    QString m_projectDir;
    QString m_pythonPath;
    QString m_configFile = QStringLiteral("config.yaml");
    QString m_lastOutput;
    bool m_intentionalStop = false;

    // Auto-restart on unexpected crash (max 3 retries with backoff)
    QTimer m_restartTimer;
    int m_restartCount = 0;
    static constexpr int kMaxRestarts = 3;
};
