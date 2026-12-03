#include "repository.h"
#include "localday.h"

#include <QQmlExtensionPlugin>
#include <qqml.h>

class FocusPlannerPlugin : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)

public:
    void registerTypes(const char *uri) override
    {
        qmlRegisterType<LocalDay>(uri, 1, 0, "LocalDay");
        qmlRegisterType<Repository>(uri, 1, 0, "Repository");
    }
};

#include "plugin.moc"
