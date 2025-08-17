#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include "LabelerBackend.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    qmlRegisterType<LabelerBackend>("com.company.labeler", 1, 0, "LabelerBackend");

    QQmlApplicationEngine engine;
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("Labeler", "Main");

    return app.exec();
}
