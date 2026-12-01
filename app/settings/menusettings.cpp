#include "menusettings.h"
#include <QCoreApplication>
#include <QQuickWindow>
#include <QSettings>

MenuSettings::MenuSettings(QObject* parent) : QObject(parent)
{
    QSettings settings;
    m_DefaultHost = settings.value("menu/defaultHost").toString();
    qApp->installEventFilter(this);
}


void MenuSettings::setDefaultHost(const QString& uuid)
{
    if (m_DefaultHost == uuid) return;
    m_DefaultHost = uuid;
    QSettings().setValue("menu/defaultHost", uuid);
    emit changed();
}

void MenuSettings::setActive(bool active)
{
    if (m_Active == active) return;
    m_Active = active;
    emit activeChanged();
}

bool MenuSettings::eventFilter(QObject* watched, QEvent* event)
{
    if (!m_Active || !qobject_cast<QQuickWindow*>(watched)) return false;
    if (event->type() == QEvent::KeyPress || event->type() == QEvent::MouseButtonPress
        || event->type() == QEvent::Wheel || event->type() == QEvent::TouchBegin)
        emit userInteraction();
    return false;
}
