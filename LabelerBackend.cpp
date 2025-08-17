#include "LabelerBackend.h"
#include <QDir>
#include <QFile>
#include <QTextStream>
#include <QStandardPaths>
#include <QQueue>
#include "yaml-cpp/yaml.h"
#include <fstream>

LabelerBackend::LabelerBackend(QObject *parent) : QObject(parent)
{
}

QStringList LabelerBackend::searchImages(const QString &path)
{
    QStringList imagePaths;
    findImagesRecursively(path, imagePaths);
    return imagePaths;
}

void LabelerBackend::openProject(const QString &path, const QStringList &imagePaths)
{
    m_projectPath = QDir::fromNativeSeparators(path);
    m_projectDataPath = m_projectPath + "/data";
    QDir dir(m_projectDataPath);
    if (!dir.exists()) {
        dir.mkpath(".");
    }
    if (!dir.exists("images"))
        dir.mkdir("images");
    if (!dir.exists("labels"))
        dir.mkdir("labels");

    QString classesFilePath = m_projectDataPath + "/classes.yml";
    QFile classesFile(classesFilePath);
    if (!classesFile.exists()) {
        YAML::Emitter out;
        out << YAML::BeginSeq;
        out << YAML::EndSeq;
        std::ofstream fout(classesFilePath.toStdString());
        fout << out.c_str();
    }

    for (const QString &imagePath : imagePaths) {
        QFile f(imagePath);
        QFileInfo fileInfo(f.fileName());
        QString destPath = m_projectDataPath + "/images/" + fileInfo.fileName();
        if (!QFile::exists(destPath))
            f.copy(destPath);
    }
}

void LabelerBackend::findImagesRecursively(const QString &path, QStringList &imagePaths)
{
    QDir dir(path);
    if (dir.absolutePath() == m_projectDataPath)
        return;

    dir.setFilter(QDir::Files | QDir::NoDotAndDotDot);
    QStringList imageFilters;
    imageFilters << "*.jpg" << "*.jpeg" << "*.png" << "*.bmp";
    QStringList files = dir.entryList(imageFilters, QDir::Files);
    for(const QString& file : files)
    {
        imagePaths.append(dir.absoluteFilePath(file));
    }

    dir.setFilter(QDir::Dirs | QDir::NoDotAndDotDot);
    QStringList dirList = dir.entryList();
    for (const QString &subdir : dirList) {
        findImagesRecursively(path + "/" + subdir, imagePaths);
    }
}

QStringList LabelerBackend::getImageList()
{
    QDir dir(m_projectDataPath + "/images");
    return dir.entryList(QStringList() << "*.jpg" << "*.jpeg" << "*.png" << "*.bmp", QDir::Files);
}

QStringList LabelerBackend::getImageQueue()
{
    QDir dir(m_projectDataPath + "/images");
    return dir.entryList(QStringList() << "*.jpg" << "*.jpeg" << "*.png" << "*.bmp", QDir::Files);
}

QStringList LabelerBackend::getClasses()
{
    QStringList classes;
    QString classesFilePath = m_projectDataPath + "/classes.yml";
    try {
        YAML::Node config = YAML::LoadFile(classesFilePath.toStdString());
        for (const auto& node : config) {
            classes.append(QString::fromStdString(node.as<std::string>()));
        }
    } catch (const YAML::Exception &e) {
        // handle exception
    }
    return classes;
}

void LabelerBackend::addClass(const QString &className)
{
    QString classesFilePath = m_projectDataPath + "/classes.yml";
    try {
        YAML::Node config = YAML::LoadFile(classesFilePath.toStdString());
        config.push_back(className.toStdString());
        std::ofstream fout(classesFilePath.toStdString());
        fout << config;
    } catch (const YAML::Exception &e) {
        // handle exception
    }
}

void LabelerBackend::saveBoundingBox(const QString &imageName, int classIndex, const QVariantMap &box)
{
    QString labelFileName = imageName.left(imageName.lastIndexOf('.')) + ".txt";
    QFile labelFile(m_projectDataPath + "/labels/" + labelFileName);
    if (labelFile.open(QIODevice::Append))
    {        QTextStream out(&labelFile);
        out << classIndex << " " << box["x"].toDouble() << " " << box["y"].toDouble() << " " << box["width"].toDouble() << " " << box["height"].toDouble() << "\n";
    }
}

QString LabelerBackend::getProjectDataPath()
{
    return m_projectDataPath;
}
