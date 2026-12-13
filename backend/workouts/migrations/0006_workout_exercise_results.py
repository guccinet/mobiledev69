from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("workouts", "0005_alter_challenge_focus"),
    ]

    operations = [
        migrations.AddField(
            model_name="workout",
            name="exercise_results",
            field=models.JSONField(default=list),
        ),
    ]
