# christmas-mashup
Christmas-themed Linux and DevOps challenge with Vagrant virtual machines.

## Вимоги до робочого середовища

Для розгортання та запуску інфраструктури проєкту необхідно встановити:

- **Git** — для клонування репозиторію.
- **Vagrant** — для створення та керування віртуальними машинами.
- **VirtualBox** — провайдер віртуалізації для Vagrant.

Додаткові вимоги:

- доступ до інтернету для завантаження базових образів віртуальних машин;
- щонайменше 6 ГБ вільної оперативної пам'яті для одночасної роботи трьох віртуальних машин;
- достатньо вільного місця на диску для зберігання образів і віртуальних машин.

### Доступ до репозиторію

Якщо репозиторій публічний, для його клонування достатньо мати посилання. Обліковий запис GitHub та додаткові права доступу не потрібні.

### Початок роботи

Після встановлення необхідного програмного забезпечення клонуйте репозиторій:

```bash
git clone https://github.com/phpspec2-alt/christmas-mashup.git
cd christmas-mashup/infrastructure
vagrant up
```

Після цього кожен зможе працювати зі своїми машинами:
```bash
vagrant status
vagrant ssh vm1
vagrant ssh router
vagrant ssh vm3
```
____
Процедура оновлення образів
```bash
cd christmas-mashup
git pull
cd infrastructure
vagrant destroy -f
vagrant up
```
