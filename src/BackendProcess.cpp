// BackendProcess: Manages a local clymene Python backend process.

#include "BackendProcess.h"

#include <QDebug>
#include <QDir>
#include <QFileInfo>

BackendProcess::BackendProcess(QObject *parent)
    : QObject(parent)
{
    connect(&m_process, &QProcess::started,
            this, &BackendProcess::onProcessStarted);
    connect(&m_process, &QProcess::finished,
            this, &BackendProcess::onProcessFinished);
    connect(&m_process, &QProcess::errorOccurred,
            this, &BackendProcess::onProcessError);
    connect(&m_process, &QProcess::readyReadStandardOutput,
            this, &BackendProcess::onReadyReadStdout);
    connect(&m_process, &QProcess::readyReadStandardError,
            this, &BackendProcess::onReadyReadStderr);

    m_restartTimer.setSingleShot(true);
    connect(&m_restartTimer, &QTimer::timeout, this, [this]() {
        qWarning() << "BackendProcess: auto-restart attempt" << (m_restartCount + 1);
        start();
    });

    // Default python path: try "python" (expects it on PATH)
    m_pythonPath = QStringLiteral("python");
}

BackendProcess::~BackendProcess()
{
    m_intentionalStop = true;
    if (m_process.state() != QProcess::NotRunning) {
        m_process.terminate();
        if (!m_process.waitForFinished(3000)) {
            m_process.kill();
            m_process.waitForFinished(1000);
        }
    }
}

bool BackendProcess::isRunning() const
{
    return m_process.state() != QProcess::NotRunning;
}

QString BackendProcess::projectDir() const { return m_projectDir; }
void BackendProcess::setProjectDir(const QString &dir)
{
    if (m_projectDir != dir) {
        m_projectDir = dir;
        emit projectDirChanged();
    }
}

QString BackendProcess::pythonPath() const { return m_pythonPath; }
void BackendProcess::setPythonPath(const QString &path)
{
    if (m_pythonPath != path) {
        m_pythonPath = path;
        emit pythonPathChanged();
    }
}

QString BackendProcess::configFile() const { return m_configFile; }
void BackendProcess::setConfigFile(const QString &file)
{
    if (m_configFile != file) {
        m_configFile = file;
        emit configFileChanged();
    }
}

QString BackendProcess::lastOutput() const { return m_lastOutput; }

void BackendProcess::start()
{
    if (m_process.state() != QProcess::NotRunning) {
        qWarning() << "BackendProcess: already running";
        return;
    }

    if (m_projectDir.isEmpty()) {
        emit processError(QStringLiteral("Project directory not set"));
        return;
    }

    QDir dir(m_projectDir);
    if (!dir.exists()) {
        emit processError(QStringLiteral("Project directory does not exist: %1").arg(m_projectDir));
        return;
    }

    // Check that config file exists
    QString configPath = dir.filePath(m_configFile);
    if (!QFileInfo::exists(configPath)) {
        emit processError(QStringLiteral("Config file not found: %1").arg(configPath));
        return;
    }

    m_intentionalStop = false;
    m_process.setWorkingDirectory(m_projectDir);
    m_process.setProcessChannelMode(QProcess::SeparateChannels);

    QStringList args = {
        QStringLiteral("-m"),
        QStringLiteral("clymene"),
        QStringLiteral("--config"),
        m_configFile,
    };

    qInfo() << "BackendProcess: starting" << m_pythonPath << args
            << "in" << m_projectDir;

    m_process.start(m_pythonPath, args);
}

void BackendProcess::stop()
{
    if (m_process.state() == QProcess::NotRunning) {
        return;
    }

    m_intentionalStop = true;
    m_restartTimer.stop();
    m_restartCount = 0;

    // Send Ctrl+C equivalent (terminate), then force kill after timeout
    m_process.terminate();
    if (!m_process.waitForFinished(5000)) {
        qWarning() << "BackendProcess: terminate timeout, killing";
        m_process.kill();
    }
}

void BackendProcess::restart()
{
    m_restartCount = 0;
    stop();
    // Small delay to let the port release
    QTimer::singleShot(1000, this, &BackendProcess::start);
}

void BackendProcess::killOrphans(int backendPort, int jupiterPort)
{
    // Stop our own managed process first
    stop();

    // Use platform-specific commands to find and kill processes on the given ports
    QStringList ports = { QString::number(backendPort), QString::number(jupiterPort) };
    int killed = 0;

    for (const QString &port : ports) {
#ifdef Q_OS_WIN
        // netstat -ano | findstr :PORT | findstr LISTENING -> extract PID
        QProcess netstat;
        netstat.start(QStringLiteral("cmd"), {
            QStringLiteral("/C"),
            QStringLiteral("netstat -ano | findstr :%1 | findstr LISTENING").arg(port)
        });
        netstat.waitForFinished(5000);
        QString output = QString::fromLocal8Bit(netstat.readAllStandardOutput());
        for (const QString &line : output.split('\n', Qt::SkipEmptyParts)) {
            QStringList fields = line.simplified().split(' ', Qt::SkipEmptyParts);
            if (fields.size() >= 5) {
                QString pid = fields.last();
                bool ok = false;
                int pidNum = pid.toInt(&ok);
                if (ok && pidNum > 0) {
                    QProcess taskkill;
                    taskkill.start(QStringLiteral("taskkill"), {
                        QStringLiteral("/PID"), pid, QStringLiteral("/F")
                    });
                    taskkill.waitForFinished(3000);
                    qInfo() << "BackendProcess: killed PID" << pidNum << "on port" << port;
                    emit outputReceived(QStringLiteral("Killed PID %1 on port %2").arg(pid, port));
                    killed++;
                }
            }
        }
#else
        // Linux/macOS: fuser or lsof
        QProcess fuser;
        fuser.start(QStringLiteral("fuser"), {
            QStringLiteral("-k"),
            QStringLiteral("%1/tcp").arg(port)
        });
        fuser.waitForFinished(5000);
        if (fuser.exitCode() == 0) {
            qInfo() << "BackendProcess: killed process on port" << port;
            emit outputReceived(QStringLiteral("Killed process on port %1").arg(port));
            killed++;
        }
#endif
    }

    if (killed == 0) {
        emit outputReceived(QStringLiteral("No orphaned processes found on ports %1, %2")
                           .arg(backendPort).arg(jupiterPort));
    }
}

// --- Slots ---

void BackendProcess::onProcessStarted()
{
    m_restartCount = 0;
    emit runningChanged();
    emit started();
    qInfo() << "BackendProcess: clymene started (PID:" << m_process.processId() << ")";
}

void BackendProcess::onProcessFinished(int exitCode, QProcess::ExitStatus exitStatus)
{
    emit runningChanged();
    emit stopped(exitCode);
    qInfo() << "BackendProcess: clymene exited with code" << exitCode
            << (exitStatus == QProcess::CrashExit ? "(crash)" : "(normal)");

    // Auto-restart on unexpected crash
    if (!m_intentionalStop && m_restartCount < kMaxRestarts) {
        int delayMs = 2000 * (m_restartCount + 1); // 2s, 4s, 6s
        qWarning() << "BackendProcess: scheduling auto-restart in" << delayMs << "ms";
        m_restartCount++;
        m_restartTimer.start(delayMs);
    } else if (!m_intentionalStop) {
        emit processError(QStringLiteral("Backend crashed %1 times, giving up").arg(kMaxRestarts));
    }
}

void BackendProcess::onProcessError(QProcess::ProcessError error)
{
    QString msg;
    switch (error) {
    case QProcess::FailedToStart:
        msg = QStringLiteral("Failed to start: check python path '%1'").arg(m_pythonPath);
        break;
    case QProcess::Crashed:
        msg = QStringLiteral("Process crashed");
        break;
    case QProcess::Timedout:
        msg = QStringLiteral("Process timed out");
        break;
    default:
        msg = QStringLiteral("Process error: %1").arg(error);
        break;
    }
    emit processError(msg);
}

void BackendProcess::onReadyReadStdout()
{
    QByteArray data = m_process.readAllStandardOutput();
    QString text = QString::fromUtf8(data).trimmed();
    if (!text.isEmpty()) {
        m_lastOutput = text;
        emit outputReceived(text);
    }
}

void BackendProcess::onReadyReadStderr()
{
    // clymene logs to stderr (Python logging default)
    QByteArray data = m_process.readAllStandardError();
    QString text = QString::fromUtf8(data).trimmed();
    if (!text.isEmpty()) {
        m_lastOutput = text;
        emit outputReceived(text);
    }
}
