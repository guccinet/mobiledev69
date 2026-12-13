from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("workouts", "0006_workout_exercise_results"),
    ]

    operations = [
        migrations.AddField(
            model_name="workout",
            name="started_at",
            field=models.DateTimeField(blank=True, null=True),
        ),
    ]
