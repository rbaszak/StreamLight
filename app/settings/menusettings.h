#pragma once

#include <QObject>
class MenuSettings : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString defaultHost READ defaultHost WRITE setDefaultHost NOTIFY changed)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
public:
    explicit MenuSettings(QObject* parent = nullptr);
    QString defaultHost() const { return m_DefaultHost; }
    bool active() const { return m_Active; }
    void setDefaultHost(const QString& uuid);
    void setActive(bool active);
signals:
    void changed();
    void activeChanged();
    void userInteraction();
protected:
    bool eventFilter(QObject* watched, QEvent* event) override;
private:
    QString m_DefaultHost;
    bool m_Active = false;
};
