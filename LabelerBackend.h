#ifndef LABELERBACKEND_H
#define LABELERBACKEND_H

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>

class LabelerBackend : public QObject
{
    Q_OBJECT
public:
    explicit LabelerBackend(QObject *parent = nullptr);

    Q_INVOKABLE void openProject(const QString &path, const QStringList &imagePaths);
    Q_INVOKABLE QStringList searchImages(const QString &path);
    Q_INVOKABLE QStringList getImageList();
    Q_INVOKABLE QStringList getImageQueue();
    Q_INVOKABLE QStringList getClasses();
    Q_INVOKABLE void addClass(const QString &className);
    Q_INVOKABLE void saveBoundingBox(const QString &imageName, int classIndex, const QVariantMap &box);
    Q_INVOKABLE QString getProjectDataPath();

private:
    void findImagesRecursively(const QString &path, QStringList &imagePaths);

    QString m_projectPath;
    QString m_projectDataPath;
};

#endif // LABELERBACKEND_H